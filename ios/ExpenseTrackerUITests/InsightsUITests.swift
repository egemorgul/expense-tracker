import XCTest

/// Insights' month-over-month comparison and each category's trend.
final class InsightsUITests: UITestCase {
    func testComparisonShowsWhatGrewSinceLastMonth() {
        addExpense(amount: "12.50")
        XCTAssertTrue(app.staticTexts[euros("12.5")].firstMatch.waitForExistence(timeout: 15))

        app.tabBars.buttons["Insights"].tap()

        let lastMonth = Calendar.current.date(byAdding: .month, value: -1, to: .now)!
        XCTAssertTrue(app.staticTexts["Compared with \(lastMonth.formatted(.dateTime.month(.wide)))"].waitForExistence(timeout: 15))
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "up \(euros("12.5")), new")).firstMatch
        XCTAssertTrue(scrollClearOfAddButton(row), "Nothing was spent last month, so the category is new")

        row.tap()

        XCTAssertTrue(app.staticTexts["Last 6 months"].waitForExistence(timeout: 15), "The category page shows its own trend")
    }
}
