import SwiftData
import SwiftUI

/// Deletes an expense, a balance entry, a bill or a quick add, pays a bill or records a quick add,
/// and offers to undo it for a few seconds. The offer rebuilds what was deleted from its backup record, rather than going through an
/// `UndoManager`, which would undo whatever changed last.
struct UndoableDelete {
    /// Set by `ContentView`, which shows the offer with `undoBanner`.
    var offer: (UndoOffer) -> Void = { _ in }

    func callAsFunction(_ expense: Expense) {
        let record = Backup.ExpenseRecord(expense)
        delete(expense, message: "Expense deleted", restore: record.makeExpense)
    }

    func callAsFunction(_ entry: BalanceEntry) {
        let record = Backup.BalanceEntryRecord(entry)
        let message = if entry.source != nil {
            "Transfer deleted"
        } else if entry.isStartingBalance {
            "Starting balance deleted"
        } else {
            "Income deleted"
        }
        delete(entry, message: message, restore: record.makeEntry)
    }

    func callAsFunction(_ bill: Bill) {
        let record = Backup.BillRecord(bill)
        delete(bill, message: "Bill deleted") { try? record.makeBill() }
    }

    func callAsFunction(_ quick: QuickExpense) {
        let record = Backup.QuickExpenseRecord(quick)
        let context = quick.modelContext
        delete(quick, message: "Quick add deleted") {
            guard let restored = try? record.makeQuickExpense() else { return nil }
            // A button made since may have taken this one's place, so it goes after the others.
            let orders = (try? context?.fetch(FetchDescriptor<QuickExpense>()).map(\.order)) ?? []
            if orders.contains(restored.order) { restored.order = (orders.max() ?? -1) + 1 }
            return restored
        }
    }

    /// Adds the quick add's expense, dated `date`. Undo takes away only that expense, so the button
    /// stays. A failed save is rolled back and thrown, for the caller to show.
    func record(_ quick: QuickExpense, at date: Date = .now) throws {
        guard let context = quick.modelContext else { return }
        let expense = Expense(amount: quick.amount, categoryName: quick.categoryName, note: quick.name, date: date, account: quick.account)
        context.insert(expense)
        try context.saveNow()
        offer(UndoOffer(message: "\(quick.name) \(quick.amount.euros) added") {
            guard !expense.isDeleted else { return }
            context.delete(expense)
            try? context.saveNow()
        })
    }

    /// Records an Apple Pay suggestion as an expense dated when it was paid, and remembers the shop's
    /// category. The suggestion leaves the queue only once the expense is saved; Undo puts it back.
    func record(_ suggestion: PaymentSuggestion, categoryName: String, store: PaymentSuggestionStore, in context: ModelContext) throws {
        let expense = Expense(amount: suggestion.amount, categoryName: categoryName, note: suggestion.merchant, date: suggestion.date, account: .main)
        context.insert(expense)
        try context.saveNow()
        store.remove(id: suggestion.id)
        store.remember(categoryName: categoryName, for: suggestion.merchant)
        offer(UndoOffer(message: "\(suggestion.merchant) \(suggestion.amount.euros) added") {
            if !expense.isDeleted {
                context.delete(expense)
                // Put the payment back only once its expense is gone, or recording it again would add it twice.
                guard (try? context.saveNow()) != nil else { return }
            }
            store.insert(suggestion)
        })
    }

    /// Takes an Apple Pay suggestion off Home without recording it. Undo puts it back, since ✕ sits
    /// next to Record and the payment would otherwise be gone.
    func dismiss(_ suggestion: PaymentSuggestion, store: PaymentSuggestionStore) {
        store.remove(id: suggestion.id)
        offer(UndoOffer(message: "\(suggestion.merchant) suggestion dismissed") {
            store.insert(suggestion)
        })
    }

    /// Adds the bill's expense, dated `date`. Undo takes the expense away and puts the bill back as it was.
    func pay(_ bill: Bill, at date: Date = .now) {
        guard let context = bill.modelContext else { return }
        let record = Backup.BillRecord(bill)
        let expense = bill.pay(in: context, at: date)
        guard (try? context.saveNow()) != nil else { return }
        offer(UndoOffer(message: "\(record.note.isEmpty ? record.categoryName : record.note) paid") {
            if !expense.isDeleted { context.delete(expense) }
            // A paid one-off bill is gone, so it's rebuilt. Its properties can't be read any more.
            if record.repeatsMonthly, !bill.isDeleted {
                bill.paidCount = record.paidCount
            } else if let restored = try? record.makeBill() {
                context.insert(restored)
            }
            try? context.saveNow()
        })
    }

    /// A delete that can't be saved is rolled back, so the row comes back on its own.
    private func delete<Model: PersistentModel>(_ model: Model, message: String, restore: @escaping () -> Model?) {
        guard let context = model.modelContext else { return }
        context.delete(model)
        guard (try? context.saveNow()) != nil else { return }
        offer(UndoOffer(message: message) {
            guard let restored = restore() else { return }
            context.insert(restored)
            try? context.saveNow()
        })
    }
}

struct UndoOffer: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let undo: () -> Void

    static func == (lhs: UndoOffer, rhs: UndoOffer) -> Bool {
        lhs.id == rhs.id
    }
}

extension EnvironmentValues {
    @Entry var undoableDelete = UndoableDelete()
}

extension View {
    /// Shows the latest delete's undo offer along the bottom of a tab, above the tab bar.
    func undoBanner(_ offer: Binding<UndoOffer?>) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            UndoBanner(offer: offer)
        }
    }
}

private struct UndoBanner: View {
    private static let duration = Duration.seconds(6)

    @Binding var offer: UndoOffer?

    var body: some View {
        if let current = offer {
            HStack {
                Text(current.message)
                    .font(.subheadline)
                Spacer()
                Button("Undo") {
                    current.undo()
                    offer = nil
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accent)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, 18)
            .background(Color.card, in: Capsule())
            .overlay { Capsule().strokeBorder(Color.hairline) }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: current.id) {
                AccessibilityNotification.Announcement(current.message).post()
                // A newer offer cancels this wait, and must not be cleared by it.
                guard (try? await Task.sleep(for: Self.duration)) != nil else { return }
                withAnimation { offer = nil }
            }
        }
    }
}
