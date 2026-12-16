import SwiftData
import SwiftUI

/// Adds a new expense, or changes an existing one when given `editing`.
struct ExpenseFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseCategory.sortOrder) private var categories: [ExpenseCategory]

    let balances: Balances
    private let expense: Expense?

    @State private var amountText: String
    @State private var account: BalanceAccount
    @State private var categoryName: String
    @State private var note: String
    @State private var date: Date
    /// Only offered when adding. Repeating expenses are managed from Activity.
    @State private var repeatsMonthly = false
    @State private var saveError: String?
    /// Guards against a second tap on Save adding the same thing again while the form closes.
    @State private var hasSaved = false

    /// Called with the category after a successful save, for a form opened from an Apple Pay suggestion.
    private var onSaved: ((String) -> Void)?

    /// A new expense filled in from an Apple Pay payment. A non-euro amount is left empty, with the
    /// original amount in the note, since only the user knows what it came to in euros.
    init(balances: Balances, suggestion: PaymentSuggestion, onSaved: @escaping (String) -> Void) {
        self.init(balances: balances)
        _amountText = State(initialValue: suggestion.isEuro ? suggestion.amount.amountInputText() : "")
        _note = State(initialValue: suggestion.isEuro ? suggestion.merchant : "\(suggestion.merchant) (\(suggestion.displayAmount))")
        _date = State(initialValue: suggestion.date)
        self.onSaved = onSaved
    }

    init(balances: Balances, editing expense: Expense? = nil) {
        self.balances = balances
        self.expense = expense
        _amountText = State(initialValue: expense.map { $0.amount.amountInputText() } ?? "")
        _account = State(initialValue: expense?.account ?? .main)
        _categoryName = State(initialValue: expense?.categoryName ?? "")
        _note = State(initialValue: expense?.note ?? "")
        _date = State(initialValue: expense?.date ?? .now)
    }

    private var amount: Decimal? {
        Decimal(amountInput: amountText).flatMap { $0 > 0 ? $0 : nil }
    }

    /// The balance already has the edited expense taken out, so its own amount is available to it.
    private var available: Decimal {
        guard let expense, expense.account == account else { return balances[account] }
        return balances[account] + expense.amount
    }

    private var exceedsBalance: Bool {
        guard let amount else { return false }
        return amount > available
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AmountField(text: $amountText)
                }

                Section("Category") {
                    CategoryPicker(categories: categories, selection: $categoryName)
                }
                .ledgerRows()

                Section {
                    Picker("Pay from", selection: $account) {
                        ForEach(BalanceAccount.allCases) { account in
                            Text(account.title).tag(account)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Pay from")
                } footer: {
                    if exceedsBalance {
                        Text("This will take \(account.title) below zero")
                            .foregroundStyle(Color.negative)
                    } else {
                        Text("\(available.euros) available")
                    }
                }
                .ledgerRows()

                Section {
                    TextField("Note (optional)", text: $note)

                    DatePicker("Date", selection: $date, displayedComponents: .date)

                    if expense == nil {
                        Toggle("Repeat monthly", isOn: $repeatsMonthly)
                    }
                } footer: {
                    if repeatsMonthly, let next = Calendar.current.date(byAdding: .month, value: 1, to: date) {
                        Text("Added again on the same day each month, next on \(next.formatted(.dateTime.day().month(.wide))). Stop it from Recurring on the Activity tab.")
                    }
                }
                .ledgerRows()
            }
            .ledgerPage()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(expense == nil ? "Add expense" : "Edit expense")
            .errorAlert("Couldn't save", message: $saveError)
            .navigationBarTitleDisplayMode(.inline)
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
                        .disabled(amount == nil || categoryName.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard !hasSaved, let amount else { return }
        if let expense {
            expense.amount = amount
            expense.categoryName = categoryName
            expense.note = note
            expense.date = date
            expense.accountName = account.rawValue
        } else {
            modelContext.insert(Expense(amount: amount, categoryName: categoryName, note: note, date: date, account: account))
            if repeatsMonthly {
                let recurring = RecurringExpense(amount: amount, categoryName: categoryName, note: note, account: account, startDate: date)
                recurring.addedCount = 1
                modelContext.insert(recurring)
                // A first date months back fills in the months since, like it does after the app was closed.
                recurring.addDueExpenses(in: modelContext, at: .now)
            }
        }
        saveError = modelContext.saveNowFailure()
        guard saveError == nil else { return }
        hasSaved = true
        onSaved?(categoryName)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

/// The categories as a grid of chips, for the expense and bill forms.
struct CategoryPicker: View {
    let categories: [ExpenseCategory]
    @Binding var selection: String

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(categories) { category in
                CategoryChip(category: category, isSelected: category.name == selection) {
                    selection = category.name
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct CategoryChip: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let category: ExpenseCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let colour = CategoryColor(rawValue: category.colorName) ?? .gray
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: category.symbolName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(isSelected ? colour.labelOnFill : category.color)
                    .accessibilityHidden(true)
                Text(category.name)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isSelected ? colour.labelOnFill : Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .background {
                if isSelected {
                    shape.fill(category.color)
                        .shadow(color: category.color.opacity(0.45), radius: 8, y: 4)
                } else {
                    shape.fill(reduceTransparency ? Color.card : Color.glassFill)
                }
            }
            .overlay {
                if !isSelected {
                    shape.strokeBorder(Color.glassEdge, lineWidth: 1)
                }
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(category.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
