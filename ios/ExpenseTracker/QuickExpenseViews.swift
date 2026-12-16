import SwiftData
import SwiftUI

/// The quick adds on Home, as a row of buttons that each add their expense in one tap.
struct QuickExpensesSection: View {
    /// In their order on Home.
    let quickExpenses: [QuickExpense]
    let categoriesByName: [String: ExpenseCategory]
    let record: (QuickExpense) -> Void
    let add: () -> Void
    let edit: (QuickExpense) -> Void
    let delete: (QuickExpense) -> Void

    var body: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickExpenses) { quick in
                        QuickExpenseChip(quick: quick, category: categoriesByName[quick.categoryName]) {
                            record(quick)
                        }
                        .contentShape(.contextMenuPreview, Capsule())
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { edit(quick) }
                            Button("Delete", systemImage: "trash", role: .destructive) { delete(quick) }
                        }
                    }
                    Button(action: add) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                            if quickExpenses.isEmpty {
                                Text("Quick add")
                            }
                        }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Color.accent)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .overlay { Capsule().strokeBorder(Color.hairline) }
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel("New quick add")
                }
                .padding(.vertical, 2)
            }
            // Lets the chips' shadows spill past the scroll view instead of being cut off.
            .scrollClipDisabled()
            .bareRow()
        }
    }
}

private struct QuickExpenseChip: View {
    let quick: QuickExpense
    let category: ExpenseCategory?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category?.symbolName ?? ExpenseCategory.defaultIcon)
                    .foregroundStyle(category?.color ?? CategoryColor.gray.color)
                Text(quick.name)
                    .foregroundStyle(Color.ink)
                Text(quick.amount.euros)
                    .foregroundStyle(Color.inkSecondary)
                    .monospacedDigit()
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .modifier(GlassBackground(cornerRadius: 22))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("Add \(quick.name), \(quick.amount.euros)")
        .accessibilityHint("Touch and hold to edit or delete")
    }
}

struct QuickExpenseFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseCategory.sortOrder) private var categories: [ExpenseCategory]
    @Query private var quickExpenses: [QuickExpense]

    private let quick: QuickExpense?

    @State private var name: String
    @State private var amountText: String
    @State private var categoryName: String
    @State private var account: BalanceAccount
    @State private var saveError: String?
    /// Guards against a second tap on Save adding the same button again while the form closes.
    @State private var hasSaved = false

    init(editing quick: QuickExpense? = nil) {
        self.quick = quick
        _name = State(initialValue: quick?.name ?? "")
        _amountText = State(initialValue: quick.map { $0.amount.amountInputText() } ?? "")
        _categoryName = State(initialValue: quick?.categoryName ?? "")
        _account = State(initialValue: quick?.account ?? .main)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var amount: Decimal? {
        Decimal(amountInput: amountText).flatMap { $0 > 0 ? $0 : nil }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AmountField(text: $amountText)
                }

                Section {
                    TextField("Name, like Lime", text: $name)
                } footer: {
                    Text("Shows on Home, and becomes the note of each expense it adds")
                }
                .ledgerRows()

                Section("Category") {
                    CategoryPicker(categories: categories, selection: $categoryName)
                }
                .ledgerRows()

                Section("Pay from") {
                    Picker("Pay from", selection: $account) {
                        ForEach(BalanceAccount.allCases) { account in
                            Text(account.title).tag(account)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .ledgerRows()
            }
            .ledgerPage()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(quick == nil ? "New quick add" : "Edit quick add")
            .navigationBarTitleDisplayMode(.inline)
            .errorAlert("Couldn't save", message: $saveError)
            .onAppear {
                if categoryName.isEmpty {
                    categoryName = categories.first?.name ?? ""
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .bold()
                        .disabled(amount == nil || trimmedName.isEmpty || categoryName.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard !hasSaved, let amount else { return }
        if let quick {
            quick.name = trimmedName
            quick.amount = amount
            quick.categoryName = categoryName
            quick.accountName = account.rawValue
        } else {
            let order = (quickExpenses.map(\.order).max() ?? -1) + 1
            modelContext.insert(QuickExpense(name: trimmedName, amount: amount, categoryName: categoryName, account: account, order: order))
        }
        saveError = modelContext.saveNowFailure()
        guard saveError == nil else { return }
        hasSaved = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}
