import Foundation

/// An Apple Pay payment the Shortcuts automation passed in, waiting for the user to record or dismiss it.
/// It isn't real data until recorded, so it's kept in user defaults, not the store.
struct PaymentSuggestion: Codable, Identifiable, Equatable {
    let id: UUID
    let amount: Decimal
    let currencyCode: String
    let merchant: String
    let date: Date

    var isEuro: Bool { currencyCode.uppercased() == "EUR" }
}

/// The queue of waiting suggestions and the category last used at each shop, in the App Group's defaults.
struct PaymentSuggestionStore {
    private static let queueKey = "paymentSuggestions"
    private static let categoriesKey = "merchantCategories"
    private static let uiTestingSuite = "ExpenseTracker.uiTesting.suggestions"
    private static var clearedForUITesting = false

    /// Posted whenever the queue changes, so Home also shows a suggestion that Undo put back.
    static let didChange = Notification.Name("PaymentSuggestionStore.didChange")

    let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// The App Group's defaults, or under `-uiTesting` a separate suite emptied once per launch.
    static var live: PaymentSuggestionStore {
        guard ProcessInfo.processInfo.arguments.contains("-uiTesting") else {
            return PaymentSuggestionStore(defaults: UserDefaults(suiteName: WidgetSnapshot.appGroup) ?? .standard)
        }
        let defaults = UserDefaults(suiteName: uiTestingSuite)!
        if !clearedForUITesting {
            clearedForUITesting = true
            defaults.removePersistentDomain(forName: uiTestingSuite)
        }
        return PaymentSuggestionStore(defaults: defaults)
    }

    /// Oldest first.
    var pending: [PaymentSuggestion] {
        guard let data = defaults.data(forKey: Self.queueKey),
              let queue = try? JSONDecoder().decode([PaymentSuggestion].self, from: data) else { return [] }
        return queue.sorted { $0.date < $1.date }
    }

    /// Refunds and zero amounts aren't spending, so they're dropped.
    @discardableResult
    func add(amount: Decimal, currencyCode: String, merchant: String?, at date: Date) -> PaymentSuggestion? {
        guard amount > 0 else { return nil }
        let name = merchant?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let suggestion = PaymentSuggestion(id: UUID(), amount: amount, currencyCode: currencyCode,
                                           merchant: name.isEmpty ? "Apple Pay" : name, date: date)
        insert(suggestion)
        return suggestion
    }

    func insert(_ suggestion: PaymentSuggestion) {
        save(pending.filter { $0.id != suggestion.id } + [suggestion])
    }

    func remove(id: UUID) {
        save(pending.filter { $0.id != id })
    }

    func rememberedCategory(for merchant: String) -> String? {
        categories[Self.key(merchant)]
    }

    func remember(categoryName: String, for merchant: String) {
        var all = categories
        all[Self.key(merchant)] = categoryName
        defaults.set(all, forKey: Self.categoriesKey)
    }

    /// The category Record can use without asking: only for euro payments at a shop whose remembered
    /// category still exists.
    func categoryForOneTap(_ suggestion: PaymentSuggestion, existing: [String]) -> String? {
        guard suggestion.isEuro, let name = rememberedCategory(for: suggestion.merchant), existing.contains(name) else { return nil }
        return name
    }

    private var categories: [String: String] {
        defaults.dictionary(forKey: Self.categoriesKey) as? [String: String] ?? [:]
    }

    private func save(_ queue: [PaymentSuggestion]) {
        defaults.set(try? JSONEncoder().encode(queue), forKey: Self.queueKey)
        NotificationCenter.default.post(name: Self.didChange, object: nil)
    }

    private static func key(_ merchant: String) -> String {
        merchant.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
