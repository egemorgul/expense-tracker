import SwiftData
import XCTest
@testable import ExpenseTracker

/// The store as shipped before categories became a model: expenses only.
private enum StoreV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date

        init(amount: Decimal, categoryName: String, note: String, date: Date) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
        }
    }
}

/// The store as shipped before balances: expenses and categories.
private enum StoreV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, ExpenseCategory.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date

        init(amount: Decimal, categoryName: String, note: String, date: Date) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int

        init(name: String, icon: String, colorName: String, sortOrder: Int) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
        }
    }
}

/// The store as shipped before an expense could choose its account.
private enum StoreV3: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, ExpenseCategory.self, BalanceEntry.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date

        init(amount: Decimal, categoryName: String, note: String, date: Date) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int

        init(name: String, icon: String, colorName: String, sortOrder: Int) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
        }
    }
}

/// The store as shipped before money added could be marked as a starting balance.
private enum StoreV4: VersionedSchema {
    static var versionIdentifier = Schema.Version(4, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, ExpenseCategory.self, BalanceEntry.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int

        init(name: String, icon: String, colorName: String, sortOrder: Int) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
        }
    }
}

/// The store as shipped before budgets.
private enum StoreV5: VersionedSchema {
    static var versionIdentifier = Schema.Version(5, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, ExpenseCategory.self, BalanceEntry.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int

        init(name: String, icon: String, colorName: String, sortOrder: Int) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date
        var isStartingBalance: Bool = false

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date, isStartingBalance: Bool) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
            self.isStartingBalance = isStartingBalance
        }
    }
}

/// The store as shipped before categories could have a monthly budget and expenses could repeat.
private enum StoreV6: VersionedSchema {
    static var versionIdentifier = Schema.Version(6, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, ExpenseCategory.self, BalanceEntry.self, Budget.self] }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int

        init(name: String, icon: String, colorName: String, sortOrder: Int) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date
        var isStartingBalance: Bool = false

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date, isStartingBalance: Bool) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
            self.isStartingBalance = isStartingBalance
        }
    }

    @Model
    final class Budget {
        var amount: Decimal
        var startDate: Date
        var endDate: Date?

        init(amount: Decimal, startDate: Date, endDate: Date?) {
            self.amount = amount
            self.startDate = startDate
            self.endDate = endDate
        }
    }
}

/// The store as shipped before bills.
private enum StoreV7: VersionedSchema {
    static var versionIdentifier = Schema.Version(7, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Expense.self, ExpenseCategory.self, BalanceEntry.self, Budget.self, RecurringExpense.self]
    }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int
        var monthlyBudget: Decimal?

        init(name: String, icon: String, colorName: String, sortOrder: Int, monthlyBudget: Decimal?) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
            self.monthlyBudget = monthlyBudget
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date
        var isStartingBalance: Bool = false

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date, isStartingBalance: Bool) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
            self.isStartingBalance = isStartingBalance
        }
    }

    @Model
    final class Budget {
        var amount: Decimal
        var startDate: Date
        var endDate: Date?

        init(amount: Decimal, startDate: Date, endDate: Date?) {
            self.amount = amount
            self.startDate = startDate
            self.endDate = endDate
        }
    }

    @Model
    final class RecurringExpense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var accountName: String
        var startDate: Date
        var addedCount: Int

        init(amount: Decimal, categoryName: String, note: String, accountName: String, startDate: Date, addedCount: Int) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.accountName = accountName
            self.startDate = startDate
            self.addedCount = addedCount
        }
    }
}

/// The store as shipped before quick-add buttons.
private enum StoreV8: VersionedSchema {
    static var versionIdentifier = Schema.Version(8, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Expense.self, ExpenseCategory.self, BalanceEntry.self, Budget.self, RecurringExpense.self, Bill.self]
    }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int
        var monthlyBudget: Decimal?

        init(name: String, icon: String, colorName: String, sortOrder: Int, monthlyBudget: Decimal?) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
            self.monthlyBudget = monthlyBudget
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date
        var isStartingBalance: Bool = false

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date, isStartingBalance: Bool) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
            self.isStartingBalance = isStartingBalance
        }
    }

    @Model
    final class Budget {
        var amount: Decimal
        var startDate: Date
        var endDate: Date?

        init(amount: Decimal, startDate: Date, endDate: Date?) {
            self.amount = amount
            self.startDate = startDate
            self.endDate = endDate
        }
    }

    @Model
    final class RecurringExpense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var accountName: String
        var startDate: Date
        var addedCount: Int

        init(amount: Decimal, categoryName: String, note: String, accountName: String, startDate: Date, addedCount: Int) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.accountName = accountName
            self.startDate = startDate
            self.addedCount = addedCount
        }
    }

    @Model
    final class Bill {
        var amount: Decimal
        var categoryName: String
        var note: String
        var accountName: String
        var firstDueDate: Date
        var paidCount: Int
        var repeatsMonthly: Bool
        var remindsMe: Bool

        init(amount: Decimal, categoryName: String, note: String, accountName: String, firstDueDate: Date, paidCount: Int, repeatsMonthly: Bool, remindsMe: Bool) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.accountName = accountName
            self.firstDueDate = firstDueDate
            self.paidCount = paidCount
            self.repeatsMonthly = repeatsMonthly
            self.remindsMe = remindsMe
        }
    }
}

/// The store as shipped before income could top up the budget.
private enum StoreV9: VersionedSchema {
    static var versionIdentifier = Schema.Version(9, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Expense.self, ExpenseCategory.self, BalanceEntry.self, Budget.self, RecurringExpense.self, Bill.self, QuickExpense.self]
    }

    @Model
    final class Expense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var date: Date
        var accountName: String?

        init(amount: Decimal, categoryName: String, note: String, date: Date, accountName: String?) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.date = date
            self.accountName = accountName
        }
    }

    @Model
    final class ExpenseCategory {
        var name: String
        var icon: String
        var colorName: String
        var sortOrder: Int
        var monthlyBudget: Decimal?

        init(name: String, icon: String, colorName: String, sortOrder: Int, monthlyBudget: Decimal?) {
            self.name = name
            self.icon = icon
            self.colorName = colorName
            self.sortOrder = sortOrder
            self.monthlyBudget = monthlyBudget
        }
    }

    @Model
    final class BalanceEntry {
        var amount: Decimal
        var sourceName: String?
        var destinationName: String
        var date: Date
        var isStartingBalance: Bool = false

        init(amount: Decimal, sourceName: String?, destinationName: String, date: Date, isStartingBalance: Bool) {
            self.amount = amount
            self.sourceName = sourceName
            self.destinationName = destinationName
            self.date = date
            self.isStartingBalance = isStartingBalance
        }
    }

    @Model
    final class Budget {
        var amount: Decimal
        var startDate: Date
        var endDate: Date?

        init(amount: Decimal, startDate: Date, endDate: Date?) {
            self.amount = amount
            self.startDate = startDate
            self.endDate = endDate
        }
    }

    @Model
    final class RecurringExpense {
        var amount: Decimal
        var categoryName: String
        var note: String
        var accountName: String
        var startDate: Date
        var addedCount: Int

        init(amount: Decimal, categoryName: String, note: String, accountName: String, startDate: Date, addedCount: Int) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.accountName = accountName
            self.startDate = startDate
            self.addedCount = addedCount
        }
    }

    @Model
    final class Bill {
        var amount: Decimal
        var categoryName: String
        var note: String
        var accountName: String
        var firstDueDate: Date
        var paidCount: Int
        var repeatsMonthly: Bool
        var remindsMe: Bool

        init(amount: Decimal, categoryName: String, note: String, accountName: String, firstDueDate: Date, paidCount: Int, repeatsMonthly: Bool, remindsMe: Bool) {
            self.amount = amount
            self.categoryName = categoryName
            self.note = note
            self.accountName = accountName
            self.firstDueDate = firstDueDate
            self.paidCount = paidCount
            self.repeatsMonthly = repeatsMonthly
            self.remindsMe = remindsMe
        }
    }

    @Model
    final class QuickExpense {
        var name: String
        var amount: Decimal
        var categoryName: String
        var accountName: String
        var order: Int

        init(name: String, amount: Decimal, categoryName: String, accountName: String, order: Int) {
            self.name = name
            self.amount = amount
            self.categoryName = categoryName
            self.accountName = accountName
            self.order = order
        }
    }
}

final class StoreMigrationTests: XCTestCase {
    private var directory: URL!
    private var storeURL: URL { directory.appending(path: "test.store") }

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: directory)
    }

    func testExistingStoreKeepsItsExpensesAndGainsTheDefaultCategories() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV1.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV1.Expense(amount: Decimal(string: "12.50")!, categoryName: "Food", note: "Lunch", date: date))
            context.insert(StoreV1.Expense(amount: 7, categoryName: "Other", note: "", date: date))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>(sortBy: [SortDescriptor(\.amount, order: .reverse)]))
        XCTAssertEqual(expenses.map(\.amount), [Decimal(string: "12.50")!, 7])
        XCTAssertEqual(expenses.map(\.categoryName), ["Food", "Other"])
        XCTAssertEqual(expenses.map(\.note), ["Lunch", ""])
        XCTAssertEqual(expenses.map(\.date), [date, date])

        let categories = try context.fetch(FetchDescriptor<ExpenseCategory>(sortBy: [SortDescriptor(\.sortOrder)]))
        XCTAssertEqual(categories.map(\.name), ["Food", "Transport", "Shopping", "Health", "Entertainment", "Bills", "Other"])
    }

    func testStoreWithCategoriesKeepsThemAndStartsWithNoBalanceEntries() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV2.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV2.ExpenseCategory(name: "Pets", icon: "🐶", colorName: "teal", sortOrder: 0))
            context.insert(StoreV2.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let categories = try context.fetch(FetchDescriptor<ExpenseCategory>())
        XCTAssertEqual(categories.map(\.name), ["Pets"])
        XCTAssertEqual(categories.map(\.icon), ["🐶"])
        XCTAssertEqual(categories.map(\.colorName), ["teal"])

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.categoryName), ["Pets"])
        XCTAssertEqual(expenses.map(\.note), ["Treats"])
        XCTAssertEqual(expenses.map(\.date), [date])

        XCTAssertEqual(try context.fetchCount(FetchDescriptor<BalanceEntry>()), 0)
    }

    func testExistingExpensesAndBalanceEntriesStayOnTheMainBalance() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV3.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV3.ExpenseCategory(name: "Pets", icon: "🐶", colorName: "teal", sortOrder: 0))
            context.insert(StoreV3.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date))
            context.insert(StoreV3.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date))
            context.insert(StoreV3.BalanceEntry(amount: 30, sourceName: "spending", destinationName: "savings", date: date))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.categoryName), ["Pets"])
        XCTAssertEqual(expenses.map(\.note), ["Treats"])
        XCTAssertEqual(expenses.map(\.date), [date])
        XCTAssertEqual(expenses.map(\.account), [.main])

        XCTAssertEqual(try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.name), ["Pets"])

        let balances = Balances(entries: try context.fetch(FetchDescriptor<BalanceEntry>()), expenses: expenses)
        XCTAssertEqual(balances[.main], 41)
        XCTAssertEqual(balances[.savings], 30)
    }

    func testExistingDataIsKeptAndNoEntryBecomesAStartingBalance() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV4.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV4.ExpenseCategory(name: "Pets", icon: "🐶", colorName: "teal", sortOrder: 0))
            context.insert(StoreV4.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date, accountName: "cash"))
            context.insert(StoreV4.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date))
            context.insert(StoreV4.BalanceEntry(amount: 30, sourceName: "spending", destinationName: "cash", date: date))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.note), ["Treats"])
        XCTAssertEqual(expenses.map(\.date), [date])
        XCTAssertEqual(expenses.map(\.account), [.cash])

        XCTAssertEqual(try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.name), ["Pets"])

        let entries = try context.fetch(FetchDescriptor<BalanceEntry>())
        XCTAssertEqual(entries.count, 2)
        XCTAssertTrue(entries.allSatisfy { !$0.isStartingBalance })
        XCTAssertEqual(entries.filter(\.countsAsIncome).map(\.amount), [80])

        let balances = Balances(entries: entries, expenses: expenses)
        XCTAssertEqual(balances[.main], 50)
        XCTAssertEqual(balances[.cash], 21)
    }

    func testStartingBalanceFlagSurvivesARelaunch() throws {
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            context.insert(BalanceEntry(amount: 80, source: nil, destination: .main, date: .now, isStartingBalance: true))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.isStartingBalance), [true])
    }

    func testExistingDataIsKeptAndThereIsNoBudgetYet() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV5.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV5.ExpenseCategory(name: "Pets", icon: "🐶", colorName: "teal", sortOrder: 0))
            context.insert(StoreV5.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date, accountName: "cash"))
            context.insert(StoreV5.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date, isStartingBalance: true))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.note), ["Treats"])
        XCTAssertEqual(expenses.map(\.date), [date])
        XCTAssertEqual(expenses.map(\.account), [.cash])
        XCTAssertEqual(try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.name), ["Pets"])
        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.isStartingBalance), [true])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Budget>()), 0)
    }

    func testBudgetSurvivesARelaunch() throws {
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        let end = start.addingTimeInterval(86_400 * 10)
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            context.insert(Budget(plan: BudgetPlan(amount: Decimal(string: "1000.50")!, start: start, end: end)))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let budgets = try context.fetch(FetchDescriptor<Budget>())
        XCTAssertEqual(budgets.map(\.plan), [BudgetPlan(amount: Decimal(string: "1000.50")!, start: start, end: end)])
    }

    func testDeletedDefaultCategoriesStayDeletedAfterRelaunch() throws {
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            let food = try context.fetch(FetchDescriptor<ExpenseCategory>()).first { $0.name == "Food" }
            context.delete(try XCTUnwrap(food))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let names = try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.name)
        XCTAssertEqual(names.count, 6)
        XCTAssertFalse(names.contains("Food"))
    }

    func testExistingDataIsKeptWithNoCategoryBudgetsOrRecurringExpenses() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV6.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV6.ExpenseCategory(name: "Pets", icon: "pawprint", colorName: "teal", sortOrder: 0))
            context.insert(StoreV6.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date, accountName: "cash"))
            context.insert(StoreV6.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date, isStartingBalance: true))
            context.insert(StoreV6.Budget(amount: 300, startDate: date, endDate: nil))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.account), [.cash])
        let categories = try context.fetch(FetchDescriptor<ExpenseCategory>())
        XCTAssertEqual(categories.map(\.name), ["Pets"])
        XCTAssertEqual(categories.map(\.monthlyBudget), [nil])
        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.isStartingBalance), [true])
        XCTAssertEqual(try context.fetch(FetchDescriptor<Budget>()).map(\.amount), [300])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<RecurringExpense>()), 0)
    }

    func testCategoryBudgetAndRecurringExpenseSurviveARelaunch() throws {
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            let food = try XCTUnwrap(try context.fetch(FetchDescriptor<ExpenseCategory>()).first { $0.name == "Food" })
            food.monthlyBudget = Decimal(string: "250.50")
            let rent = RecurringExpense(amount: 900, categoryName: "Bills", note: "Rent", account: .main, startDate: start)
            rent.addedCount = 3
            context.insert(rent)
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let food = try context.fetch(FetchDescriptor<ExpenseCategory>()).first { $0.name == "Food" }
        XCTAssertEqual(food?.monthlyBudget, Decimal(string: "250.50"))
        let recurring = try context.fetch(FetchDescriptor<RecurringExpense>())
        XCTAssertEqual(recurring.map(\.note), ["Rent"])
        XCTAssertEqual(recurring.map(\.startDate), [start])
        XCTAssertEqual(recurring.map(\.addedCount), [3])
    }

    func testExistingDataIsKeptWithNoBills() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV7.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV7.ExpenseCategory(name: "Pets", icon: "pawprint", colorName: "teal", sortOrder: 0, monthlyBudget: 40))
            context.insert(StoreV7.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date, accountName: "cash"))
            context.insert(StoreV7.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date, isStartingBalance: true))
            context.insert(StoreV7.Budget(amount: 300, startDate: date, endDate: nil))
            context.insert(StoreV7.RecurringExpense(amount: 700, categoryName: "Pets", note: "Rent", accountName: "spending", startDate: date, addedCount: 2))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.account), [.cash])
        XCTAssertEqual(try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.monthlyBudget), [40])
        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.isStartingBalance), [true])
        XCTAssertEqual(try context.fetch(FetchDescriptor<Budget>()).map(\.amount), [300])
        XCTAssertEqual(try context.fetch(FetchDescriptor<RecurringExpense>()).map(\.addedCount), [2])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Bill>()), 0)
    }

    func testBillSurvivesARelaunch() throws {
        let due = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            let gas = Bill(amount: Decimal(string: "61.20")!, categoryName: "Bills", note: "Gas", account: .cash, dueDate: due, repeatsMonthly: true, remindsMe: true)
            gas.paidCount = 2
            context.insert(gas)
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let bills = try context.fetch(FetchDescriptor<Bill>())
        XCTAssertEqual(bills.map(Backup.BillRecord.init), [
            .init(amount: "61.2", categoryName: "Bills", note: "Gas", accountName: "cash", firstDueDate: due, paidCount: 2, repeatsMonthly: true, remindsMe: true),
        ])
    }

    func testExistingDataIsKeptWithNoQuickExpenses() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let old = try ModelContainer(for: Schema(versionedSchema: StoreV8.self), configurations: ModelConfiguration(url: storeURL))
            let context = ModelContext(old)
            context.insert(StoreV8.ExpenseCategory(name: "Pets", icon: "pawprint", colorName: "teal", sortOrder: 0, monthlyBudget: 40))
            context.insert(StoreV8.Expense(amount: 9, categoryName: "Pets", note: "Treats", date: date, accountName: "cash"))
            context.insert(StoreV8.BalanceEntry(amount: 80, sourceName: nil, destinationName: "spending", date: date, isStartingBalance: true))
            context.insert(StoreV8.Budget(amount: 300, startDate: date, endDate: nil))
            context.insert(StoreV8.RecurringExpense(amount: 700, categoryName: "Pets", note: "Rent", accountName: "spending", startDate: date, addedCount: 2))
            context.insert(StoreV8.Bill(amount: 61, categoryName: "Pets", note: "Vet", accountName: "cash", firstDueDate: date, paidCount: 1, repeatsMonthly: true, remindsMe: false))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let expenses = try context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(expenses.map(\.amount), [9])
        XCTAssertEqual(expenses.map(\.account), [.cash])
        XCTAssertEqual(try context.fetch(FetchDescriptor<ExpenseCategory>()).map(\.monthlyBudget), [40])
        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.isStartingBalance), [true])
        XCTAssertEqual(try context.fetch(FetchDescriptor<Budget>()).map(\.amount), [300])
        XCTAssertEqual(try context.fetch(FetchDescriptor<RecurringExpense>()).map(\.addedCount), [2])
        XCTAssertEqual(try context.fetch(FetchDescriptor<Bill>()).map(Backup.BillRecord.init), [
            .init(amount: "61", categoryName: "Pets", note: "Vet", accountName: "cash", firstDueDate: date, paidCount: 1, repeatsMonthly: true, remindsMe: false),
        ])
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<QuickExpense>()), 0)
    }

    func testQuickExpenseSurvivesARelaunch() throws {
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            context.insert(QuickExpense(name: "Lime", amount: Decimal(string: "1.80")!, categoryName: "Transport", account: .cash, order: 2))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let quick = try context.fetch(FetchDescriptor<QuickExpense>())
        XCTAssertEqual(quick.map(\.name), ["Lime"])
        XCTAssertEqual(quick.map(\.amount), [Decimal(string: "1.8")!])
        XCTAssertEqual(quick.map(\.categoryName), ["Transport"])
        XCTAssertEqual(quick.map(\.account), [.cash])
        XCTAssertEqual(quick.map(\.order), [2])
    }

    func testExistingIncomeDoesNotTopUpTheBudget() throws {
        let date = Date(timeIntervalSince1970: 1_790_000_000)
        do {
            let context = ModelContext(try ModelContainer(for: Schema(versionedSchema: StoreV9.self), configurations: ModelConfiguration(url: storeURL)))
            context.insert(StoreV9.BalanceEntry(amount: 50, sourceName: nil, destinationName: "spending", date: date, isStartingBalance: false))
            context.insert(StoreV9.QuickExpense(name: "Lime", amount: Decimal(string: "1.8")!, categoryName: "Transport", accountName: "cash", order: 0))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        let entries = try context.fetch(FetchDescriptor<BalanceEntry>())
        XCTAssertEqual(entries.map(\.amount), [50])
        XCTAssertEqual(entries.map(\.addsToBudget), [false])
        XCTAssertEqual(try context.fetch(FetchDescriptor<QuickExpense>()).map(\.name), ["Lime"])
    }

    func testBudgetTopUpSurvivesARelaunch() throws {
        do {
            let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))
            context.insert(BalanceEntry(amount: 50, source: nil, destination: .main, date: .now, addsToBudget: true))
            try context.save()
        }

        let context = ModelContext(try .forApp(ModelConfiguration(url: storeURL)))

        XCTAssertEqual(try context.fetch(FetchDescriptor<BalanceEntry>()).map(\.addsToBudget), [true])
    }
}
