import XCTest

/// Quick adds on Home, which add the same expense in one tap.
final class QuickExpenseUITests: UITestCase {
    func testQuickAddCanBeMadeTappedAndUndone() {
        let newQuickAdd = app.buttons["New quick add"]
        XCTAssertTrue(newQuickAdd.waitForExistence(timeout: 15))
        newQuickAdd.tap()
        // A comma decimal must save 1.80, not 180.
        type("1,80", into: app.textFields["Amount (€)"])
        type("Lime", into: app.textFields["Name, like Lime"])
        app.buttons["Transport"].tap()
        app.buttons["Save"].tap()

        let lime = app.buttons["Add Lime, \(euros("1.80"))"]
        XCTAssertTrue(lime.waitForExistence(timeout: 15))

        // Its category can't be deleted while a quick add uses it.
        openCategories()
        let transport = categoryRow("Transport", usage: "Used by a quick add")
        XCTAssertTrue(transport.waitForExistence(timeout: 15))
        transport.swipeLeft()
        XCTAssertFalse(app.buttons["Delete"].waitForExistence(timeout: 2))
        app.buttons["Done"].tap()
        app.tabBars.buttons["Home"].tap()

        XCTAssertTrue(lime.waitForExistence(timeout: 15))
        lime.tap()

        XCTAssertTrue(app.staticTexts["Lime \(euros("1.80")) added"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts[euros("-1.80")].exists, "The ride comes out of the main balance")

        app.buttons["Undo"].tap()

        XCTAssertTrue(app.staticTexts[euros("0")].waitForExistence(timeout: 15))
        XCTAssertTrue(lime.exists, "Undo leaves the button")
    }
}
