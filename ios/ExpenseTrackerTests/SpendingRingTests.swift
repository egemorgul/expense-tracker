import XCTest
@testable import ExpenseTracker

final class SpendingRingTests: XCTestCase {
    func testSegmentsFollowShares() {
        let segments = SpendingRing.segments([
            CategoryTotal(categoryName: "Food", subtotal: 30),
            CategoryTotal(categoryName: "Travel", subtotal: 10),
        ])

        XCTAssertEqual(segments, [
            RingSegment(categoryName: "Food", start: 0, end: 0.75),
            RingSegment(categoryName: "Travel", start: 0.75, end: 1),
        ])
    }

    func testSingleCategoryFillsRing() {
        let segments = SpendingRing.segments([CategoryTotal(categoryName: "Food", subtotal: 12.5)])

        XCTAssertEqual(segments, [RingSegment(categoryName: "Food", start: 0, end: 1)])
    }

    func testNoSpendingHasNoSegments() {
        XCTAssertEqual(SpendingRing.segments([]), [])
    }
}
