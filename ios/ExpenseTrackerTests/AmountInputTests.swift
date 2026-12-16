import XCTest
@testable import ExpenseTracker

/// Amounts put back into a form for editing, in the device region's own decimal separator.
final class AmountInputTests: XCTestCase {
    func testAmountShowsACommaOnACommaRegion() {
        XCTAssertEqual(Decimal(string: "25.21")!.amountInputText(locale: Locale(identifier: "it_IT")), "25,21")
    }

    func testAmountShowsADotOnADotRegion() {
        XCTAssertEqual(Decimal(string: "25.21")!.amountInputText(locale: Locale(identifier: "en_US")), "25.21")
    }

    func testLargeAmountsHaveNoGroupingSoTheyReadBack() {
        let text = Decimal(string: "1070.5")!.amountInputText(locale: Locale(identifier: "it_IT"))
        XCTAssertEqual(text, "1070,5")
        XCTAssertEqual(Decimal(amountInput: text), Decimal(string: "1070.5"))
    }

    func testRegionsWithTheirOwnDigitsStillReadBack() {
        let text = Decimal(string: "25.21")!.amountInputText(locale: Locale(identifier: "ar_SA"))
        XCTAssertEqual(Decimal(amountInput: text), Decimal(string: "25.21"), "Got \(text)")
    }
}
