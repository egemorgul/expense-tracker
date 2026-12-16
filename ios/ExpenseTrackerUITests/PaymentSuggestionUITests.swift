import XCTest

/// Apple Pay payments queued by the Shortcuts action, offered on Home.
final class PaymentSuggestionUITests: UITestCase {
    override var launchArguments: [String] {
        super.launchArguments + ["-seedPaymentSuggestion", "Carrefour 0613|25,21|EUR", "Carrefour 0613|3,58|EUR", "Shop USA|10|USD"]
    }

    func testSuggestionsCanBeRecordedOpenedAndDismissed() {
        // A new shop asks for a category first.
        let record = app.buttons["Record Carrefour 0613, \(euros("25.21"))"]
        XCTAssertTrue(record.waitForExistence(timeout: 15))
        record.tap()
        XCTAssertTrue(app.staticTexts["Category for Carrefour 0613"].waitForExistence(timeout: 15))
        app.buttons["Food"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Carrefour 0613 \(euros("25.21")) added"].waitForExistence(timeout: 15))

        // The same shop again is one tap.
        app.buttons["Record Carrefour 0613, \(euros("3.58"))"].tap()
        XCTAssertTrue(app.staticTexts["Carrefour 0613 \(euros("3.58")) added"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["Category for Carrefour 0613"].exists)
        XCTAssertFalse(app.buttons["Record Carrefour 0613, \(euros("3.58"))"].exists)

        // Undo takes the expense away and brings the payment back.
        app.buttons["Undo"].tap()
        let again = app.buttons["Record Carrefour 0613, \(euros("3.58"))"]
        XCTAssertTrue(again.waitForExistence(timeout: 15))
        again.tap()
        XCTAssertTrue(app.staticTexts["Carrefour 0613 \(euros("3.58")) added"].waitForExistence(timeout: 15))

        // A non-euro payment opens the form, for the euro amount.
        app.buttons["Record Shop USA, 10 USD"].tap()
        XCTAssertTrue(app.navigationBars["Add expense"].waitForExistence(timeout: 15))
        XCTAssertEqual(app.textFields["Note (optional)"].value as? String, "Shop USA (10 USD)")
        app.buttons["Cancel"].tap()

        let dismiss = app.buttons["Dismiss Shop USA, 10 USD"]
        XCTAssertTrue(dismiss.waitForExistence(timeout: 15))
        dismiss.tap()
        // A stray ✕ can be undone.
        app.buttons["Undo"].tap()
        XCTAssertTrue(dismiss.waitForExistence(timeout: 15))
        dismiss.tap()
        XCTAssertFalse(app.staticTexts["From Apple Pay"].waitForExistence(timeout: 2))
    }
}
