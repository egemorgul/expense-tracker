import SwiftData
import SwiftUI

private enum AppTab {
    case home, activity, insights
}

/// The forms that open over every tab. Only one sheet can be up at a time, so one value says which.
private enum AppSheet: Identifiable {
    case addExpense
    case editExpense(EditRequest<Expense>)
    case editIncome(EditRequest<BalanceEntry>)

    var id: String {
        switch self {
        case .addExpense: "addExpense"
        case .editExpense(let request): request.id.uuidString
        case .editIncome(let request): request.id.uuidString
        }
    }
}

struct ContentView: View {
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query(sort: \ExpenseCategory.sortOrder) private var categories: [ExpenseCategory]
    @Query private var balanceEntries: [BalanceEntry]
    /// There's at most one, sorted so that `first` would always pick the same one regardless.
    @Query(sort: \Budget.startDate) private var budgets: [Budget]
    @Query private var bills: [Bill]
    @Query(sort: \QuickExpense.order) private var quickExpenses: [QuickExpense]
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    /// Moves on when the day changes, so the budget gets each new day's figure.
    @State private var now = Date.now
    @State private var tab = AppTab.home
    @State private var sheet: AppSheet?
    /// Shared by Activity and Insights, so both look at the same days.
    @State private var period = Period.month(containing: .now)
    @State private var undoOffer: UndoOffer?

    var body: some View {
        let balances = Balances(entries: balanceEntries, expenses: expenses)
        let categoriesByName = categories.byName
        let addExpense = { sheet = .addExpense }
        let editExpense = { (expense: Expense) in sheet = .editExpense(EditRequest(expense)) }
        let budget = budgets.first
        let budgetSnapshot = BudgetSnapshot(plan: budget?.plan, expenses: expenses, bills: bills, entries: balanceEntries, at: now)

        TabView(selection: $tab) {
            HomeView(
                expenses: expenses,
                categoriesByName: categoriesByName,
                balances: balances,
                bills: bills.byDueDate,
                quickExpenses: quickExpenses,
                today: now,
                budget: budget,
                budgetStatus: budgetSnapshot.status(at: now),
                addExpense: addExpense,
                editExpense: editExpense,
                showInsights: { tab = .insights },
                showActivity: { tab = .activity }
            )
            .undoBanner($undoOffer)
            .tabItem { Label("Home", systemImage: "house") }
            .tag(AppTab.home)

            ActivityView(
                entries: balanceEntries,
                expenses: expenses,
                categoriesByName: categoriesByName,
                period: $period,
                addExpense: addExpense,
                editExpense: editExpense,
                editIncome: { sheet = .editIncome(EditRequest($0)) }
            )
            .undoBanner($undoOffer)
            .tabItem { Label("Activity", systemImage: "list.bullet") }
            .tag(AppTab.activity)

            InsightsView(expenses: expenses, categoriesByName: categoriesByName, period: $period, today: now, addExpense: addExpense, editExpense: editExpense)
                .undoBanner($undoOffer)
                .tabItem { Label("Insights", systemImage: "chart.pie") }
                .tag(AppTab.insights)
        }
        .tint(.accent)
        .foregroundStyle(Color.ink)
        .animation(.default, value: undoOffer)
        .environment(\.undoableDelete, UndoableDelete { undoOffer = $0 })
        .sheet(item: $sheet) { sheet in
            Group {
                switch sheet {
                case .addExpense:
                    ExpenseFormView(balances: balances)
                case .editExpense(let request):
                    ExpenseFormView(balances: balances, editing: request.model)
                case .editIncome(let request):
                    BalanceEntryView(isTransfer: false, balances: balances, editing: request.model)
                }
            }
            .ledgerSheet()
        }
        .task(id: WidgetSnapshot(balances)) {
            WidgetSnapshot(balances).publish()
        }
        .task(id: budgetSnapshot) {
            budgetSnapshot.publish()
        }
        .task(id: bills.reminders) {
            await BillReminders.schedule(bills.reminders)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            now = .now
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = .now }
        }
        .task(id: now) {
            // Fails only when the store can't be written, and then the next day or launch tries again.
            try? RecurringExpense.addDueExpenses(in: modelContext, at: now)
        }
        .onChange(of: now) { previous, current in
            period = period.following(from: previous, to: current)
        }
        .onOpenURL { url in
            // Asking for a second sheet over an open one, such as a tab's own, fails and would leave
            // this value stuck.
            if url == WidgetLink.addExpense, !UIApplication.shared.isPresentingSheet {
                sheet = .addExpense
            }
        }
    }
}

private extension UIApplication {
    var isPresentingSheet: Bool {
        connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController?.presentedViewController != nil }
    }
}
