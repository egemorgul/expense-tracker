import SwiftData
import XCTest
@testable import ExpenseTracker

final class UndoableDeleteTests: XCTestCase {
    private var context: ModelContext!
    private var offers: [UndoOffer] = []
    private var delete: UndoableDelete!

    override func setUpWithError() throws {
        context = ModelContext(try .forApp(ModelConfiguration(isStoredInMemoryOnly: true)))
        offers = []
        delete = UndoableDelete { [unowned self] in offers.append($0) }
    }

    func testUndoBringsBackTheSameExpense() throws {
        let expense = Expense(amount: Decimal(string: "12.34")!, categoryName: "Food", note: "Lunch", date: .now, account: .cash)
        context.insert(expense)
        try context.save()
        let before = Backup.ExpenseRecord(expense)

        delete(expense)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Expense>()), 0)
        XCTAssertFalse(context.hasChanges, "The delete should be saved straight away")
        XCTAssertEqual(offers.map(\.message), ["Expense deleted"])

        offers[0].undo()

        let restored = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(restored.map(Backup.ExpenseRecord.init), [before])
        XCTAssertFalse(context.hasChanges, "The undo should be saved straight away")
    }

    func testUndoKeepsAnExpenseFromBeforeAccountsAsMain() throws {
        let expense = Expense(amount: 5, categoryName: "Food", note: "", date: .now)
        expense.accountName = nil
        context.insert(expense)

        delete(expense)
        offers[0].undo()

        XCTAssertNil(try context.fetch(FetchDescriptor<Expense>()).first?.accountName)
    }

    func testUndoBringsBackATransfer() throws {
        let transfer = BalanceEntry(amount: 40, source: .main, destination: .savings, date: .now)
        context.insert(transfer)
        let before = Backup.BalanceEntryRecord(transfer)

        delete(transfer)
        XCTAssertEqual(offers.map(\.message), ["Transfer deleted"])
        offers[0].undo()

        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(Backup.BalanceEntryRecord.init), [before])
    }

    func testMessageSaysWhatKindOfEntryWasDeleted() {
        let income = BalanceEntry(amount: 10, source: nil, destination: .main, date: .now)
        let starting = BalanceEntry(amount: 10, source: nil, destination: .main, date: .now, isStartingBalance: true)
        context.insert(income)
        context.insert(starting)

        delete(income)
        delete(starting)

        XCTAssertEqual(offers.map(\.message), ["Income deleted", "Starting balance deleted"])
    }

    private func lime() -> QuickExpense {
        let lime = QuickExpense(name: "Lime", amount: Decimal(string: "1.80")!, categoryName: "Transport", account: .cash, order: 0)
        context.insert(lime)
        return lime
    }

    func testRecordAddsOneSavedExpenseFromTheButton() throws {
        let tapped = Date(timeIntervalSince1970: 1_790_000_000)

        try delete.record(lime(), at: tapped)

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(Backup.ExpenseRecord.init), [
            .init(amount: "1.8", categoryName: "Transport", note: "Lime", date: tapped, accountName: "cash"),
        ])
        XCTAssertFalse(context.hasChanges, "The expense should be saved straight away")
        XCTAssertEqual(offers.map(\.message), ["Lime \(Decimal(string: "1.80")!.euros) added"])
    }

    func testUndoRemovesOnlyTheLatestRecordedExpense() throws {
        let lime = lime()
        try delete.record(lime, at: Date(timeIntervalSince1970: 1_790_000_000))
        try delete.record(lime, at: Date(timeIntervalSince1970: 1_790_000_060))

        offers[1].undo()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Expense>()).map(\.date), [Date(timeIntervalSince1970: 1_790_000_000)])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<QuickExpense>()), 1, "Undo leaves the button alone")
        XCTAssertFalse(context.hasChanges, "The undo should be saved straight away")
    }

    func testUndoBringsBackADeletedQuickExpense() throws {
        let quick = QuickExpense(name: "Cigarettes", amount: 6, categoryName: "Other", account: .savings, order: 3)
        context.insert(quick)
        try context.save()
        let before = Backup.QuickExpenseRecord(quick)

        delete(quick)

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<QuickExpense>()), 0)
        XCTAssertFalse(context.hasChanges, "The delete should be saved straight away")
        XCTAssertEqual(offers.map(\.message), ["Quick add deleted"])

        offers[0].undo()

        XCTAssertEqual(try context.fetch(FetchDescriptor<QuickExpense>()).map(Backup.QuickExpenseRecord.init), [before])
    }

    func testRecordingASuggestionAddsAnExpense() throws {
        let store = PaymentSuggestionStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let paidAt = Date(timeIntervalSinceReferenceDate: 819_000_000)
        let suggestion = store.add(amount: Decimal(string: "25.21")!, currencyCode: "EUR", merchant: "Carrefour 0613", at: paidAt)!

        try delete.record(suggestion, categoryName: "Grocery", store: store, in: context)

        let expense = try XCTUnwrap(try context.fetch(FetchDescriptor<Expense>()).first)
        XCTAssertEqual(expense.amount, Decimal(string: "25.21"))
        XCTAssertEqual(expense.categoryName, "Grocery")
        XCTAssertEqual(expense.note, "Carrefour 0613")
        XCTAssertEqual(expense.date, paidAt)
        XCTAssertEqual(expense.account, .main)
        XCTAssertFalse(context.hasChanges)
        XCTAssertTrue(store.pending.isEmpty)
        XCTAssertEqual(store.rememberedCategory(for: "Carrefour 0613"), "Grocery")
        XCTAssertEqual(offers.map(\.message), ["Carrefour 0613 \(Decimal(string: "25.21")!.euros) added"])
    }

    func testUndoingARecordedSuggestionBringsItBack() throws {
        let store = PaymentSuggestionStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let suggestion = store.add(amount: 3, currencyCode: "EUR", merchant: "Lime", at: .now)!

        try delete.record(suggestion, categoryName: "Lime", store: store, in: context)
        offers[0].undo()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Expense>()), 0)
        XCTAssertEqual(store.pending, [suggestion])
    }

    func testDismissingASuggestionCanBeUndone() {
        let store = PaymentSuggestionStore(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let suggestion = store.add(amount: 3, currencyCode: "EUR", merchant: "Lime", at: .now)!

        delete.dismiss(suggestion, store: store)

        XCTAssertTrue(store.pending.isEmpty)
        XCTAssertEqual(offers.map(\.message), ["Lime suggestion dismissed"])

        offers[0].undo()

        XCTAssertEqual(store.pending, [suggestion])
    }

    func testUndoingAQuickExpenseDeleteKeepsOrdersUnique() throws {
        let first = QuickExpense(name: "Lime", amount: 1, categoryName: "Transport", account: .main, order: 0)
        let last = QuickExpense(name: "Coffee", amount: 2, categoryName: "Food", account: .main, order: 1)
        context.insert(first)
        context.insert(last)
        try context.save()

        delete(last)
        // A new button made meanwhile takes the next free order, which is the deleted one's.
        context.insert(QuickExpense(name: "Bread", amount: 3, categoryName: "Food", account: .main, order: 1))
        try context.save()
        offers[0].undo()

        let orders = try context.fetch(FetchDescriptor<QuickExpense>()).map(\.order)
        XCTAssertEqual(Set(orders).count, 3, "Each button keeps its own place: \(orders)")
    }
}
