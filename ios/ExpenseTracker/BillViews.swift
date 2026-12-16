import SwiftData
import SwiftUI

/// An unpaid bill on Home, with how long is left to pay it and a button to mark it paid.
struct BillRow: View {
    let bill: Bill
    let category: ExpenseCategory?
    let today: Date
    let pay: () -> Void

    var body: some View {
        let days = bill.daysUntilDue(at: today)

        HStack(spacing: 12) {
            CategoryBadge(category: category)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(bill.title)
                    if bill.repeatsMonthly {
                        Image(systemName: "repeat")
                            .font(.caption)
                            .foregroundStyle(Color.inkSecondary)
                            .accessibilityLabel("Monthly")
                    }
                }
                Text(Self.dueText(days: days, dueDate: bill.dueDate(), account: bill.account))
                    .font(.caption.weight(days <= 0 ? .semibold : .regular))
                    .foregroundStyle(days < 0 ? Color.negative : days == 0 ? Color.ink : Color.inkSecondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(bill.amount.euros)
                .font(.money(.body))
            Button(action: pay) {
                Text("Pay")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.onBrand)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 32)
                    .background(Color.brand, in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Mark \(bill.title) as paid")
        }
    }

    static func dueText(days: Int, dueDate: Date, account: BalanceAccount) -> String {
        let when = switch days {
        case ..<(-1): "Overdue by \(-days) days"
        case -1: "Overdue since yesterday"
        case 0: "Due today"
        case 1: "Due tomorrow"
        default: "Due \(dueDate.formatted(.dateTime.day().month(.abbreviated))), in \(days) days"
        }
        return account == .main ? when : "\(when) · \(account.title)"
    }
}

/// Adds a bill to pay later, or changes one when given `editing`.
struct BillFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseCategory.sortOrder) private var categories: [ExpenseCategory]

    private let bill: Bill?

    @State private var amountText: String
    @State private var account: BalanceAccount
    @State private var categoryName: String
    @State private var note: String
    @State private var dueDate: Date
    @State private var repeatsMonthly: Bool
    @State private var remindsMe: Bool
    @State private var saveError: String?
    /// Guards against a second tap on Save adding the same bill again while the form closes.
    @State private var hasSaved = false

    init(editing bill: Bill? = nil) {
        self.bill = bill
        _amountText = State(initialValue: bill.map { $0.amount.amountInputText() } ?? "")
        _account = State(initialValue: bill?.account ?? .main)
        _categoryName = State(initialValue: bill?.categoryName ?? "")
        _note = State(initialValue: bill?.note ?? "")
        _dueDate = State(initialValue: bill?.dueDate() ?? .now)
        _repeatsMonthly = State(initialValue: bill?.repeatsMonthly ?? false)
        _remindsMe = State(initialValue: bill?.remindsMe ?? true)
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
                    Text("Comes out of \(account.title) when you mark it paid")
                }
                .ledgerRows()

                Section {
                    TextField("Note, like Gas bill", text: $note)
                    DatePicker("Due", selection: $dueDate, displayedComponents: .date)
                    Toggle("Repeat monthly", isOn: $repeatsMonthly)
                    Toggle("Remind me", isOn: $remindsMe)
                } footer: {
                    Text(footer)
                }
                .ledgerRows()
            }
            .ledgerPage()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(bill == nil ? "Add bill" : "Edit bill")
            .navigationBarTitleDisplayMode(.inline)
            .errorAlert("Couldn't save", message: $saveError)
            .onAppear {
                if categoryName.isEmpty {
                    categoryName = categories.first { $0.name == "Bills" }?.name ?? categories.first?.name ?? ""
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

    private var footer: String {
        var parts: [String] = []
        if repeatsMonthly { parts.append("After you pay it, it comes back due on the same day next month.") }
        if remindsMe { parts.append("You'll get a notification at 9:00 the day before and on the due day.") }
        return parts.joined(separator: " ")
    }

    private func save() {
        guard !hasSaved, let amount else { return }
        if let bill {
            bill.amount = amount
            bill.categoryName = categoryName
            bill.note = note
            bill.accountName = account.rawValue
            bill.repeatsMonthly = repeatsMonthly
            bill.remindsMe = remindsMe
            if !Calendar.current.isDate(dueDate, inSameDayAs: bill.dueDate()) {
                bill.reschedule(to: dueDate)
            }
        } else {
            modelContext.insert(Bill(
                amount: amount,
                categoryName: categoryName,
                note: note,
                account: account,
                dueDate: dueDate,
                repeatsMonthly: repeatsMonthly,
                remindsMe: remindsMe
            ))
        }
        saveError = modelContext.saveNowFailure()
        guard saveError == nil else { return }
        hasSaved = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}
