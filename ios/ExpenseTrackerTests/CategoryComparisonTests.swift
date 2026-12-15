import XCTest
@testable import ExpenseTracker

final class CategoryComparisonTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "GMT")!
        return calendar
    }()

    private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func spent(_ amount: Decimal, on date: Date, in category: String = "Food") -> Expense {
        Expense(amount: amount, categoryName: category, note: "", date: date)
    }

    private func comparison(_ expenses: [Expense], month: Date, at date: Date) -> CategoryComparison {
        CategoryComparison(expenses: expenses, month: Period.month(containing: month, calendar: calendar), at: date, calendar: calendar)
    }

    func testMidMonthComparesWithLastMonthUpToTheSameDay() {
        let result = comparison([
            spent(10, on: day(2026, 12, 3)),
            spent(20, on: day(2026, 11, 10)),
            spent(50, on: day(2026, 11, 20)),
        ], month: day(2026, 12, 1), at: day(2026, 12, 15))

        XCTAssertEqual(result.rows, [CategoryChange(categoryName: "Food", current: 10, previous: 20)])
        XCTAssertEqual(result.lastComparedDay, 15)
        XCTAssertEqual(result.previousFullTotal, 70)
        XCTAssertEqual(result.previousMonth, day(2026, 11, 1, hour: 0))
    }

    func testThirtyFirstComparesWithAllOfAShorterMonth() {
        let result = comparison([
            spent(5, on: day(2026, 11, 30, hour: 23)),
        ], month: day(2026, 12, 1), at: day(2026, 12, 31))

        XCTAssertEqual(result.rows.map(\.previous), [5])
        XCTAssertEqual(result.lastComparedDay, 31)
    }

    func testLaterDatedExpensesWaitUntilTheirDay() {
        let result = comparison([
            spent(8, on: day(2026, 12, 15, hour: 23)),
            spent(99, on: day(2026, 12, 20)),
        ], month: day(2026, 12, 1), at: day(2026, 12, 15, hour: 9))

        XCTAssertEqual(result.rows.map(\.current), [8])
        XCTAssertEqual(result.datedLater, 99, "The footer says what's left out, so it matches the month's total")
    }

    func testPastMonthHasNothingDatedLater() {
        let result = comparison([spent(30, on: day(2026, 11, 28))], month: day(2026, 11, 1), at: day(2026, 12, 15))

        XCTAssertEqual(result.datedLater, 0)
    }

    func testChangeLabelShowsTheArrowWithoutASecondSign() {
        XCTAssertEqual(CategoryChange(categoryName: "Food", current: 15, previous: 10).changeLabel, "▲ \(Decimal(5).euros)")
        XCTAssertEqual(CategoryChange(categoryName: "Food", current: 0, previous: 30).changeLabel, "▼ \(Decimal(30).euros)")
        XCTAssertEqual(CategoryChange(categoryName: "Food", current: 6, previous: 0).changeLabel, "new")
        XCTAssertEqual(CategoryChange(categoryName: "Food", current: 4, previous: 4).changeLabel, "same")
    }

    func testPastMonthComparesWholeMonths() {
        let result = comparison([
            spent(30, on: day(2026, 11, 28)),
            spent(40, on: day(2026, 10, 30)),
            spent(7, on: day(2026, 12, 2)),
        ], month: day(2026, 11, 1), at: day(2026, 12, 15))

        XCTAssertEqual(result.rows, [CategoryChange(categoryName: "Food", current: 30, previous: 40)])
        XCTAssertNil(result.lastComparedDay)
        XCTAssertEqual(result.previousFullTotal, 40)
    }

    func testJanuaryComparesWithDecemberOfTheYearBefore() {
        let result = comparison([
            spent(12, on: day(2026, 12, 5)),
            spent(3, on: day(2027, 1, 4)),
        ], month: day(2027, 1, 1), at: day(2027, 1, 10))

        XCTAssertEqual(result.rows, [CategoryChange(categoryName: "Food", current: 3, previous: 12)])
        XCTAssertEqual(result.previousMonth, day(2026, 12, 1, hour: 0))
    }

    func testRowsAreSortedByBiggestChangeAndUnusedCategoriesLeftOut() {
        let result = comparison([
            spent(15, on: day(2026, 12, 2), in: "Food"),
            spent(10, on: day(2026, 11, 2), in: "Food"),
            spent(30, on: day(2026, 11, 2), in: "Transport"),
            spent(4, on: day(2026, 9, 2), in: "Other"),
        ], month: day(2026, 12, 1), at: day(2026, 12, 15))

        XCTAssertEqual(result.rows.map(\.categoryName), ["Transport", "Food"])
        XCTAssertEqual(result.rows.map(\.change), [-30, 5])
    }

    func testCategoryOnlyThisMonthIsNewAndOnlyLastMonthIsNot() {
        let result = comparison([
            spent(6, on: day(2026, 12, 2), in: "Shopping"),
            spent(9, on: day(2026, 11, 2), in: "Health"),
        ], month: day(2026, 12, 1), at: day(2026, 12, 15))

        let byName = Dictionary(uniqueKeysWithValues: result.rows.map { ($0.categoryName, $0) })
        XCTAssertEqual(byName["Shopping"]?.isNew, true)
        XCTAssertEqual(byName["Health"]?.isNew, false)
        XCTAssertEqual(byName["Health"]?.current, 0)
    }
}
