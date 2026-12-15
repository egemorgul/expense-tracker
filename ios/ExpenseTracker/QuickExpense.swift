import Foundation
import SwiftData

/// A button on Home that adds the same expense in one tap, like a Lime ride at €1.80. What it adds
/// are ordinary expenses, so editing or deleting the button leaves the ones already added alone.
@Model
final class QuickExpense {
    var name: String
    var amount: Decimal
    var categoryName: String
    var accountName: String
    /// Where it sits in the row on Home, lowest first.
    var order: Int

    init(name: String, amount: Decimal, categoryName: String, account: BalanceAccount, order: Int) {
        self.name = name
        self.amount = amount
        self.categoryName = categoryName
        self.accountName = account.rawValue
        self.order = order
    }

    var account: BalanceAccount {
        BalanceAccount(rawValue: accountName) ?? .main
    }
}
