import XCTest
@testable import ExpenseTracker

final class CategoryDeletionTests: XCTestCase {
    func testCategoryUsedOnlyByAQuickExpenseCantBeDeleted() {
        let lime = QuickExpense(name: "Lime", amount: Decimal(string: "1.80")!, categoryName: "Transport", account: .main, order: 0)

        XCTAssertFalse(CategoryDeletion.isAllowed(categoryName: "Transport", expenses: [], quickExpenses: [lime], categoryCount: 7))
    }

    func testCategoryWithExpensesCantBeDeleted() {
        let bus = Expense(amount: 2, categoryName: "Transport", note: "", date: .now)

        XCTAssertFalse(CategoryDeletion.isAllowed(categoryName: "Transport", expenses: [bus], quickExpenses: [], categoryCount: 7))
    }

    func testUnusedCategoryCanBeDeletedUnlessItIsTheLast() {
        XCTAssertTrue(CategoryDeletion.isAllowed(categoryName: "Transport", expenses: [], quickExpenses: [], categoryCount: 2))
        XCTAssertFalse(CategoryDeletion.isAllowed(categoryName: "Transport", expenses: [], quickExpenses: [], categoryCount: 1))
    }
}
