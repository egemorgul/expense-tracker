import SwiftUI

/// Apple Pay payments waiting on Home. Record saves one, tapping the row opens the form to change it
/// first, and ✕ dismisses it. Hidden when nothing is waiting.
struct PaymentSuggestionsSection: View {
    /// Oldest first.
    let suggestions: [PaymentSuggestion]
    let categoryForOneTap: (PaymentSuggestion) -> String?
    let record: (PaymentSuggestion) -> Void
    let open: (PaymentSuggestion) -> Void
    let dismiss: (PaymentSuggestion) -> Void

    var body: some View {
        if !suggestions.isEmpty {
            Section("From Apple Pay") {
                ForEach(suggestions) { suggestion in
                    PaymentSuggestionRow(
                        suggestion: suggestion,
                        categoryName: categoryForOneTap(suggestion),
                        record: { record(suggestion) },
                        open: { open(suggestion) },
                        dismiss: { dismiss(suggestion) }
                    )
                }
            }
            .ledgerRows()
        }
    }
}

private struct PaymentSuggestionRow: View {
    let suggestion: PaymentSuggestion
    let categoryName: String?
    let record: () -> Void
    let open: () -> Void
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(suggestion.merchant)
                            .foregroundStyle(Color.ink)
                            .lineLimit(1)
                        Spacer()
                        Text(suggestion.displayAmount)
                            .foregroundStyle(Color.ink)
                            .monospacedDigit()
                    }
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Color.inkSecondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(suggestion.merchant), \(suggestion.displayAmount)")
            .accessibilityHint("Opens the expense form to change it before saving")

            Button(action: record) {
                Text("Record")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.onInk)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Color.ink, in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
                .buttonStyle(.borderless)
                .accessibilityLabel("Record \(suggestion.merchant), \(suggestion.displayAmount)")

            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .foregroundStyle(Color.inkSecondary)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Dismiss \(suggestion.merchant), \(suggestion.displayAmount)")
        }
    }

    private var detail: String {
        let time = suggestion.date.formatted(.relative(presentation: .named))
        return [time, categoryName].compactMap { $0 }.joined(separator: " · ")
    }
}

extension PaymentSuggestion {
    /// Euros as everywhere else, other currencies with their code, since their euro amount isn't known.
    var displayAmount: String {
        isEuro ? amount.euros : "\(amount.formatted()) \(currencyCode)"
    }
}
