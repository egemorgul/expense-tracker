import AppIntents
import XCTest
@testable import ExpenseTracker

final class PaymentSuggestionStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var store: PaymentSuggestionStore!
    private let t = Date(timeIntervalSinceReferenceDate: 819_000_000)

    override func setUp() {
        defaults = UserDefaults(suiteName: UUID().uuidString)!
        store = PaymentSuggestionStore(defaults: defaults)
    }

    func testAddQueuesTheSuggestion() {
        store.add(amount: Decimal(string: "25.21")!, currencyCode: "EUR", merchant: "Carrefour 0613", at: t)

        XCTAssertEqual(store.pending.count, 1)
        XCTAssertEqual(store.pending.first?.merchant, "Carrefour 0613")
        XCTAssertEqual(store.pending.first?.amount, Decimal(string: "25.21"))
        XCTAssertEqual(store.pending.first?.date, t)
        XCTAssertEqual(store.pending.first?.isEuro, true)
    }

    func testRefundsAndZeroAreIgnored() {
        XCTAssertNil(store.add(amount: -5, currencyCode: "EUR", merchant: "Shop", at: t))
        XCTAssertNil(store.add(amount: 0, currencyCode: "EUR", merchant: "Shop", at: t))
        XCTAssertTrue(store.pending.isEmpty)
    }

    func testEmptyMerchantBecomesApplePay() {
        store.add(amount: 1, currencyCode: "EUR", merchant: nil, at: t)
        store.add(amount: 2, currencyCode: "EUR", merchant: "  ", at: t.addingTimeInterval(1))

        XCTAssertEqual(store.pending.map(\.merchant), ["Apple Pay", "Apple Pay"])
    }

    func testPendingIsOldestFirst() {
        store.add(amount: 1, currencyCode: "EUR", merchant: "Later", at: t.addingTimeInterval(60))
        store.add(amount: 2, currencyCode: "EUR", merchant: "Earlier", at: t)

        XCTAssertEqual(store.pending.map(\.date), [t, t.addingTimeInterval(60)])
    }

    func testRemoveTakesOnlyThatSuggestion() {
        let first = store.add(amount: 1, currencyCode: "EUR", merchant: "Lime", at: t)!
        let second = store.add(amount: 2, currencyCode: "EUR", merchant: "Lime", at: t.addingTimeInterval(1))!

        store.remove(id: first.id)

        XCTAssertEqual(store.pending, [second])
    }

    func testQueueSurvivesANewStore() {
        let added = store.add(amount: 1, currencyCode: "EUR", merchant: "Lime", at: t)

        XCTAssertEqual(PaymentSuggestionStore(defaults: defaults).pending, [added!])
    }

    func testRememberedCategoryIgnoresCaseAndSpaces() {
        store.remember(categoryName: "Grocery", for: "Carrefour 0613")

        XCTAssertEqual(store.rememberedCategory(for: " CARREFOUR 0613 "), "Grocery")
        XCTAssertNil(store.rememberedCategory(for: "Esselunga"))
    }

    func testNonEuroIsNotEuro() {
        XCTAssertEqual(store.add(amount: 10, currencyCode: "USD", merchant: "Shop", at: t)?.isEuro, false)
    }

    func testIntentQueuesASuggestion() {
        SuggestExpenseIntent.suggest(amount: IntentCurrencyAmount(amount: Decimal(string: "3.2")!, currencyCode: "EUR"),
                                     merchant: "Café Nero", in: store, at: t)

        XCTAssertEqual(store.pending.map(\.merchant), ["Café Nero"])
        XCTAssertEqual(store.pending.first?.amount, Decimal(string: "3.2"))
    }

    func testOneTapNeedsAKnownExistingCategory() {
        let shop = store.add(amount: 5, currencyCode: "EUR", merchant: "Carrefour 0613", at: t)!
        XCTAssertNil(store.categoryForOneTap(shop, existing: ["Grocery"]))

        store.remember(categoryName: "Grocery", for: "Carrefour 0613")
        XCTAssertEqual(store.categoryForOneTap(shop, existing: ["Grocery"]), "Grocery")
        XCTAssertNil(store.categoryForOneTap(shop, existing: []), "A deleted category can't be used")

        let dollars = store.add(amount: 5, currencyCode: "USD", merchant: "Carrefour 0613", at: t)!
        XCTAssertNil(store.categoryForOneTap(dollars, existing: ["Grocery"]), "Non-euro payments open the form")
    }
}
