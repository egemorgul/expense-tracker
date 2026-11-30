import XCTest

/// Bills to pay later, on Home.
final class BillUITests: UITestCase {
    func testBillCanBeAddedPaidAndThePaymentUndone() {
        app.buttons["Add a bill to pay later"].tap()
        type("60", into: app.textFields["Amount (€)"])
        type("Gas", into: app.textFields["Note, like Gas bill"])
        app.buttons["Save"].tap()

        let pay = app.buttons["Mark Gas as paid"]
        XCTAssertTrue(pay.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Due today"].exists)
        XCTAssertTrue(app.staticTexts["\(euros("-60")) after upcoming bills"].exists, "Not paid yet, so only the forecast changes")

        pay.tap()

        XCTAssertTrue(app.staticTexts["Gas paid"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Add a bill to pay later"].exists)
        XCTAssertFalse(pay.exists)
        XCTAssertTrue(app.staticTexts[euros("-60")].exists, "The payment comes out of the main balance")

        app.buttons["Undo"].tap()

        XCTAssertTrue(pay.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts[euros("0")].exists)
    }
}
