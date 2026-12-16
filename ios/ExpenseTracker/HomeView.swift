import SwiftData
import SwiftUI

/// The forms Home opens. Only one sheet can be up at a time, so one value says which.
private enum HomeSheet: Identifiable {
    case addMoney
    case moveMoney
    case editBudget
    case addBill
    case editBill(EditRequest<Bill>)
    case addQuickExpense
    case editQuickExpense(EditRequest<QuickExpense>)
    case recordSuggestion(PaymentSuggestion)

    var id: String {
        switch self {
        case .addMoney: "addMoney"
        case .moveMoney: "moveMoney"
        case .editBudget: "editBudget"
        case .addBill: "addBill"
        case .editBill(let request): request.id.uuidString
        case .addQuickExpense: "addQuickExpense"
        case .editQuickExpense(let request): request.id.uuidString
        case .recordSuggestion(let suggestion): suggestion.id.uuidString
        }
    }
}

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoableDelete) private var undoableDelete
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \ExpenseCategory.sortOrder) private var categories: [ExpenseCategory]
    @AppStorage(BackupReminder.key) private var lastBackupSeconds: Double = 0
    @State private var backupFlow = BackupFlow()
    @State private var isShowingHistory = false
    @State private var sheet: HomeSheet?
    @State private var saveError: String?
    @State private var suggestions = PaymentSuggestionStore.live.pending
    /// A suggestion from a shop without a remembered category, waiting for one to be picked.
    @State private var choosingCategoryFor: PaymentSuggestion?

    let expenses: [Expense]
    let categoriesByName: [String: ExpenseCategory]
    let balances: Balances
    /// Soonest first.
    let bills: [Bill]
    /// In their order on Home.
    let quickExpenses: [QuickExpense]
    let today: Date
    let budget: Budget?
    /// Nil when there's no budget.
    let budgetStatus: BudgetStatus?
    let addExpense: () -> Void
    let editExpense: (Expense) -> Void
    let showInsights: () -> Void
    let showActivity: () -> Void

    var body: some View {
        let month = Period.month(containing: today)
        let monthExpenses = expenses.within(from: month.from, to: month.to)
        let lastBackup = lastBackupSeconds > 0 ? Date(timeIntervalSince1970: lastBackupSeconds) : nil
        let hasData = !expenses.isEmpty || balances[.main] != 0 || balances[.savings] != 0 || balances[.cash] != 0

        NavigationStack {
            List {
                Section {
                    Text(today.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.largeTitle.bold())
                        .bareRow()
                }

                BalancesSection(
                    balances: balances,
                    billsDue: bills.total(from: .main),
                    showHistory: { isShowingHistory = true },
                    addMoney: { sheet = .addMoney },
                    moveMoney: { sheet = .moveMoney }
                )

                PaymentSuggestionsSection(
                    suggestions: suggestions,
                    categoryForOneTap: categoryForOneTap,
                    record: recordSuggestion,
                    open: { sheet = .recordSuggestion($0) },
                    dismiss: dismissSuggestion
                )

                QuickExpensesSection(
                    quickExpenses: quickExpenses,
                    categoriesByName: categoriesByName,
                    record: record,
                    add: { sheet = .addQuickExpense },
                    edit: { sheet = .editQuickExpense(EditRequest($0)) },
                    delete: { undoableDelete($0) }
                )

                if BackupReminder.isDue(lastBackup: lastBackup, hasData: hasData, at: today) {
                    Section {
                        BackupReminderCard(lastBackup: lastBackup, backUp: backUp)
                    }
                    .ledgerRows()
                }

                UpcomingBillsSection(
                    bills: bills,
                    categoriesByName: categoriesByName,
                    today: today,
                    addBill: { sheet = .addBill },
                    editBill: { sheet = .editBill(EditRequest($0)) }
                )

                BudgetSection(status: budgetStatus, editBudget: { sheet = .editBudget })

                Section {
                    MonthSummary(
                        total: monthExpenses.total,
                        totals: monthExpenses.categoryTotals,
                        categoriesByName: categoriesByName,
                        showInsights: showInsights
                    )
                }
                .ledgerRows()

                RecentExpensesSection(
                    expenses: expenses,
                    categoriesByName: categoriesByName,
                    editExpense: editExpense,
                    showActivity: showActivity
                )
            }
            .ledgerPage()
            .listSectionSpacing(16)
            // An empty, solid bar rather than a hidden one, so the page scrolls under the paper and not
            // under the status bar. A large title would hold the date, but iOS 26 doesn't draw it here.
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Backup", systemImage: "externaldrive") {
                        Button("Back up", systemImage: "square.and.arrow.up", action: backUp)
                        Button("Restore from backup", systemImage: "arrow.counterclockwise") {
                            backupFlow.isImporting = true
                        }
                    }
                }
            }
            .navigationDestination(isPresented: $isShowingHistory) {
                BalanceHistoryView(balances: balances)
            }
            .addExpenseButton(action: addExpense)
            .backupFlow(backupFlow)
            .errorAlert("Couldn't save", message: $saveError)
            .confirmationDialog(
                "Category for \(choosingCategoryFor?.merchant ?? "")",
                isPresented: Binding(get: { choosingCategoryFor != nil }, set: { if !$0 { choosingCategoryFor = nil } }),
                titleVisibility: .visible,
                presenting: choosingCategoryFor
            ) { suggestion in
                ForEach(categories) { category in
                    Button(category.name) { record(suggestion, as: category.name) }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { reloadSuggestions() }
            }
            .onReceive(NotificationCenter.default.publisher(for: PaymentSuggestionStore.didChange)) { _ in
                reloadSuggestions()
            }
            .sheet(item: $sheet) { sheet in
                Group {
                    switch sheet {
                    case .addMoney:
                        BalanceEntryView(isTransfer: false, balances: balances)
                    case .moveMoney:
                        BalanceEntryView(isTransfer: true, balances: balances)
                    case .editBudget:
                        BudgetFormView(editing: budget)
                    case .addBill:
                        BillFormView()
                    case .editBill(let request):
                        BillFormView(editing: request.model)
                    case .addQuickExpense:
                        QuickExpenseFormView()
                    case .editQuickExpense(let request):
                        QuickExpenseFormView(editing: request.model)
                    case .recordSuggestion(let suggestion):
                        ExpenseFormView(balances: balances, suggestion: suggestion) { categoryName in
                            let store = PaymentSuggestionStore.live
                            store.remove(id: suggestion.id)
                            store.remember(categoryName: categoryName, for: suggestion.merchant)
                        }
                    }
                }
                .ledgerSheet()
            }
        }
    }

    private func record(_ quick: QuickExpense) {
        do {
            try undoableDelete.record(quick)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func categoryForOneTap(_ suggestion: PaymentSuggestion) -> String? {
        PaymentSuggestionStore.live.categoryForOneTap(suggestion, existing: categories.map(\.name))
    }

    private func recordSuggestion(_ suggestion: PaymentSuggestion) {
        if let categoryName = categoryForOneTap(suggestion) {
            record(suggestion, as: categoryName)
        } else if suggestion.isEuro {
            choosingCategoryFor = suggestion
        } else {
            sheet = .recordSuggestion(suggestion)
        }
    }

    private func record(_ suggestion: PaymentSuggestion, as categoryName: String) {
        do {
            try undoableDelete.record(suggestion, categoryName: categoryName, store: .live, in: modelContext)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func dismissSuggestion(_ suggestion: PaymentSuggestion) {
        undoableDelete.dismiss(suggestion, store: .live)
    }

    private func reloadSuggestions() {
        suggestions = PaymentSuggestionStore.live.pending
    }

    private func backUp() {
        backupFlow.backUp(from: modelContext)
    }
}

// MARK: - Sections

private struct BalancesSection: View {
    let balances: Balances
    /// The next payment of each unpaid bill paid from the main balance.
    let billsDue: Decimal
    let showHistory: () -> Void
    let addMoney: () -> Void
    let moveMoney: () -> Void

    var body: some View {
        Section {
            MainBalanceCard(
                balance: balances[.main],
                billsDue: billsDue,
                showHistory: showHistory,
                addMoney: addMoney,
                moveMoney: moveMoney
            )
            .bareRow()

            HStack(spacing: 12) {
                AccountTile(account: .savings, caption: "Set aside", value: balances[.savings])
                AccountTile(account: .cash, caption: "On hand", value: balances[.cash])
            }
            .bareRow()
            .padding(.top, 12)
        }
    }
}

private struct UpcomingBillsSection: View {
    @Environment(\.undoableDelete) private var delete

    /// Soonest first.
    let bills: [Bill]
    let categoriesByName: [String: ExpenseCategory]
    let today: Date
    let addBill: () -> Void
    let editBill: (Bill) -> Void

    var body: some View {
        Section {
            if bills.isEmpty {
                Button(action: addBill) {
                    Label("Add a bill to pay later", systemImage: "calendar.badge.clock")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.brand)
                }
            }
            ForEach(bills) { bill in
                BillRow(bill: bill, category: categoriesByName[bill.categoryName], today: today) {
                    delete.pay(bill)
                }
                .editDeleteSwipeActions(
                    edit: { editBill(bill) },
                    delete: { delete(bill) }
                )
            }
        } header: {
            if !bills.isEmpty {
                HStack {
                    Text("Upcoming")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Spacer()
                    Button("Add bill", action: addBill)
                        .font(.subheadline.weight(.medium))
                }
                .textCase(nil)
            }
        }
        .ledgerRows()
    }
}

private struct BudgetSection: View {
    /// Nil when there's no budget.
    let status: BudgetStatus?
    let editBudget: () -> Void

    var body: some View {
        Section {
            if let status {
                BudgetCard(status: status, edit: editBudget)
            } else {
                Button(action: editBudget) {
                    Label("Set a budget", systemImage: "calendar.badge.plus")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.brand)
                }
            }
        }
        .ledgerRows()
    }
}

private struct RecentExpensesSection: View {
    private static let recentCount = 5

    @Environment(\.undoableDelete) private var delete

    /// Latest first.
    let expenses: [Expense]
    let categoriesByName: [String: ExpenseCategory]
    let editExpense: (Expense) -> Void
    let showActivity: () -> Void

    var body: some View {
        Section {
            if expenses.isEmpty {
                Text("No expenses yet. Tap + to add one.")
                    .foregroundStyle(Color.inkSecondary)
            }
            ForEach(expenses.prefix(Self.recentCount)) { expense in
                ExpenseRow(expense: expense, category: categoriesByName[expense.categoryName])
                    .editDeleteSwipeActions(
                        edit: { editExpense(expense) },
                        delete: { delete(expense) }
                    )
            }
        } header: {
            HStack {
                Text("Recent")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Spacer()
                if expenses.count > Self.recentCount {
                    Button("See all", action: showActivity)
                        .font(.subheadline.weight(.medium))
                }
            }
            .textCase(nil)
        }
        .ledgerRows()
    }
}

// MARK: - Cards

private struct MainBalanceCard: View {
    let balance: Decimal
    /// The next payment of each unpaid bill paid from the main balance.
    let billsDue: Decimal
    let showHistory: () -> Void
    let addMoney: () -> Void
    let moveMoney: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    if balance < 0 {
                        Label("Main balance overdrawn", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Color.negative)
                    } else {
                        Caption("Main balance")
                    }
                    Spacer()
                    Button(action: showHistory) {
                        HStack(spacing: 2) {
                            Text("History")
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                        }
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableButtonStyle())
                    .foregroundStyle(Color.brand)
                    .accessibilityLabel("Balance history")
                }
                .frame(height: 24)
                Text(balance.euros)
                    .font(.system(.largeTitle, weight: .bold).monospacedDigit())
                    .foregroundStyle(balance < 0 ? Color.negative : Color.ink)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                    .animation(.default, value: balance)
                if billsDue > 0 {
                    let after = balance - billsDue
                    Text("\(after.euros) after upcoming bills")
                        .font(.subheadline)
                        .foregroundStyle(after < 0 ? Color.negative : Color.inkSecondary)
                }
            }
            HStack(spacing: 10) {
                CardButton(title: "Add money", systemImage: "plus", action: addMoney)
                CardButton(title: "Move money", systemImage: "arrow.left.arrow.right", action: moveMoney)
            }
        }
        .ledgerCard(padding: 20)
    }
}

private struct CardButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                Text(title)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Color.ink.opacity(0.05), in: Capsule())
            .overlay { Capsule().strokeBorder(Color.hairline) }
        }
        .buttonStyle(PressableButtonStyle())
    }
}

private struct AccountTile: View {
    let account: BalanceAccount
    let caption: String
    let value: Decimal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Caption(account.title)
            Text(value.euros)
                .font(.money(.title3, prominent: true))
                .foregroundStyle(value < 0 ? Color.negative : Color.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(value < 0 ? "Overdrawn" : caption)
                .font(.caption)
                .foregroundStyle(value < 0 ? Color.negative : Color.inkSecondary)
        }
        .ledgerCard()
    }
}

private struct MonthSummary: View {
    let total: Decimal
    let totals: [CategoryTotal]
    let categoriesByName: [String: ExpenseCategory]
    let showInsights: () -> Void

    var body: some View {
        Button(action: showInsights) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Caption("Spent this month")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(Color.inkSecondary)
                        .accessibilityHidden(true)
                }
                Text(total.euros)
                    .font(.money(.title, prominent: true))
                    .foregroundStyle(Color.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if !totals.isEmpty {
                    CategoryShareBar(totals: totals, categoriesByName: categoriesByName)
                }
                Text("across \(totals.count) \(totals.count == 1 ? "category" : "categories")")
                    .font(.caption)
                    .foregroundStyle(Color.inkSecondary)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint("Shows spending by category")
    }
}
