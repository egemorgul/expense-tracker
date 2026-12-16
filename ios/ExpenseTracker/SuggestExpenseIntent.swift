import AppIntents
import Foundation

/// Run by the user's Shortcuts "Transaction" automation after each Apple Pay payment. It only queues
/// a suggestion; Home offers to record it the next time the app is open.
struct SuggestExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Suggest Expense"
    static let description = IntentDescription("Queues an Apple Pay payment for Expenses to offer to record.")
    static let openAppWhenRun = false

    @Parameter(title: "Amount")
    var amount: IntentCurrencyAmount

    @Parameter(title: "Merchant")
    var merchant: String?

    /// On the main actor, like Home, so the queue is never read and rewritten from two threads at once.
    @MainActor
    func perform() async throws -> some IntentResult {
        Self.suggest(amount: amount, merchant: merchant, in: .live, at: .now)
        return .result()
    }

    static func suggest(amount: IntentCurrencyAmount, merchant: String?, in store: PaymentSuggestionStore, at date: Date) {
        store.add(amount: amount.amount, currencyCode: amount.currencyCode, merchant: merchant, at: date)
    }
}

extension PaymentSuggestionStore {
    /// UI tests pass `-seedPaymentSuggestion "merchant|amount|currency" …`, queued oldest first in that order.
    static func seedForUITesting(arguments: [String] = ProcessInfo.processInfo.arguments, now: Date = .now) {
        guard let flag = arguments.firstIndex(of: "-seedPaymentSuggestion") else { return }
        let seeds = arguments[(flag + 1)...].prefix { $0.contains("|") }
        for (index, seed) in seeds.enumerated() {
            let parts = seed.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 3, let amount = Decimal(amountInput: parts[1]) else { continue }
            let date = now.addingTimeInterval(TimeInterval((index - seeds.count) * 60))
            live.add(amount: amount, currencyCode: parts[2], merchant: parts[0], at: date)
        }
    }
}
