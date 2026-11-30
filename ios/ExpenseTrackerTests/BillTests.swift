import SwiftData
import XCTest
@testable import ExpenseTracker

final class BillTests: XCTestCase {
    private var context: ModelContext!
    private var offers: [UndoOffer] = []
    private var undoable: UndoableDelete!
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    override func setUpWithError() throws {
        context = ModelContext(try .forApp(ModelConfiguration(isStoredInMemoryOnly: true)))
        offers = []
        undoable = UndoableDelete { [unowned self] in offers.append($0) }
    }

    private func date(_ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    private func bill(_ amount: Decimal = 60, due: Date, monthly: Bool = false, account: BalanceAccount = .main) -> Bill {
        let bill = Bill(amount: amount, categoryName: "Bills", note: "Gas", account: account, dueDate: due, repeatsMonthly: monthly, remindsMe: true)
        context.insert(bill)
        return bill
    }

    func testPayingAOneOffBillAddsAnExpenseAndRemovesTheBill() throws {
        let gas = bill(due: date(12, 17), account: .cash)

        let expense = gas.pay(in: context, at: date(12, 3))
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 0)
        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses, [expense])
        XCTAssertEqual(expense.amount, 60)
        XCTAssertEqual(expense.note, "Gas")
        XCTAssertEqual(expense.categoryName, "Bills")
        XCTAssertEqual(expense.account, .cash)
        XCTAssertEqual(expense.date, date(12, 3))
    }

    func testPayingAMonthlyBillMovesItToTheSameDayNextMonth() throws {
        let rent = bill(due: date(1, 31), monthly: true)

        rent.pay(in: context, at: date(1, 30))
        XCTAssertEqual(rent.dueDate(calendar: calendar), date(2, 28))
        rent.pay(in: context, at: date(2, 27))
        XCTAssertEqual(rent.dueDate(calendar: calendar), date(3, 31), "Counts from the first due date, so it doesn't drift")
        try context.save()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Expense>()), 2)
    }

    func testReschedulingCountsLaterMonthsFromTheNewDate() {
        let rent = bill(due: date(1, 31), monthly: true)
        rent.pay(in: context, at: date(1, 30))

        rent.reschedule(to: date(3, 5))

        XCTAssertEqual(rent.dueDate(calendar: calendar), date(3, 5))
    }

    func testDaysUntilDueCountsWholeDays() {
        let gas = bill(due: date(12, 17, hour: 0))

        XCTAssertEqual(gas.daysUntilDue(at: date(12, 15, hour: 23), calendar: calendar), 2)
        XCTAssertEqual(gas.daysUntilDue(at: date(12, 17, hour: 20), calendar: calendar), 0)
        XCTAssertEqual(gas.daysUntilDue(at: date(12, 19), calendar: calendar), -2)
    }

    func testDueTextSaysHowLongIsLeft() {
        let due = date(12, 17)
        XCTAssertEqual(BillRow.dueText(days: 0, dueDate: due, account: .main), "Due today")
        XCTAssertEqual(BillRow.dueText(days: 1, dueDate: due, account: .main), "Due tomorrow")
        XCTAssertEqual(BillRow.dueText(days: -1, dueDate: due, account: .main), "Overdue since yesterday")
        XCTAssertEqual(BillRow.dueText(days: -3, dueDate: due, account: .cash), "Overdue by 3 days · Cash")
        XCTAssertTrue(BillRow.dueText(days: 14, dueDate: due, account: .main).hasSuffix("in 14 days"))
    }

    func testTotalCountsOnlyTheAccountsNextPayments() {
        let bills = [bill(60, due: date(12, 17)), bill(40, due: date(12, 20), monthly: true), bill(15, due: date(12, 1), account: .savings)]

        XCTAssertEqual(bills.total(from: .main), 100)
        XCTAssertEqual(bills.total(from: .savings), 15)
    }

    func testRemindersGoOffTheDayBeforeAndOnTheDayAtNine() {
        let reminder = BillReminder(title: "Gas", amount: 60, dueDate: date(12, 17, hour: 0))

        let alerts = BillReminders.alerts(for: [reminder], at: date(12, 1), calendar: calendar)

        XCTAssertEqual(alerts.map(\.date), [date(12, 16, hour: 9), date(12, 17, hour: 9)])
        XCTAssertEqual(alerts.map(\.title), ["Gas due tomorrow", "Gas due today"])
    }

    func testRemindersAlreadyPastAreLeftOut() {
        let reminder = BillReminder(title: "Gas", amount: 60, dueDate: date(12, 17))

        XCTAssertEqual(BillReminders.alerts(for: [reminder], at: date(12, 16, hour: 10), calendar: calendar).map(\.title), ["Gas due today"])
        XCTAssertEqual(BillReminders.alerts(for: [reminder], at: date(12, 17, hour: 10), calendar: calendar), [])
    }

    func testOnlyBillsThatRemindAreScheduled() {
        let gas = bill(due: date(12, 17))
        gas.remindsMe = false
        _ = bill(due: date(12, 20))

        XCTAssertEqual([gas].reminders, [])
        XCTAssertEqual(try context.fetch(FetchDescriptor<Bill>()).reminders.count, 1)
    }

    func testUndoingAPaymentPutsTheOneOffBillBack() throws {
        let gas = bill(due: date(12, 17))
        try context.save()
        let before = Backup.BillRecord(gas)

        undoable.pay(gas, at: date(12, 3))
        XCTAssertFalse(context.hasChanges, "Paying should be saved straight away")
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 0)
        XCTAssertEqual(offers.map(\.message), ["Gas paid"])

        offers[0].undo()

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Expense>()), 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Bill>()).map(Backup.BillRecord.init), [before])
        XCTAssertFalse(context.hasChanges)
    }

    func testUndoingAPaymentMovesTheMonthlyBillBack() throws {
        let rent = bill(due: date(1, 31), monthly: true)
        try context.save()

        undoable.pay(rent, at: date(1, 30))
        XCTAssertEqual(rent.paidCount, 1)
        offers[0].undo()

        XCTAssertEqual(rent.paidCount, 0)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Expense>()), 0)
    }

    func testDeletedBillCanBeUndone() throws {
        let gas = bill(due: date(12, 17))
        try context.save()

        undoable(gas)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 0)
        offers[0].undo()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Bill>()).map(\.note), ["Gas"])
    }

    func testBillsDontChangeTheBalance() {
        let balances = Balances(entries: [BalanceEntry(amount: 100, source: nil, destination: .main, date: date(12, 1))], expenses: [])
        _ = bill(due: date(12, 17))

        XCTAssertEqual(balances[.main], 100)
    }
}
