import SwiftData
import SwiftUI

/// Every expense in one category over the period chosen on the Insights tab, latest day first.
struct CategoryHistoryView: View {
    @Environment(\.undoableDelete) private var delete

    let categoryName: String
    let category: ExpenseCategory?
    let expenses: [Expense]
    @Binding var period: Period
    let editExpense: (Expense) -> Void

    var body: some View {
        let allCategoryExpenses = expenses.filter { $0.categoryName == categoryName }
        let categoryExpenses = allCategoryExpenses.within(from: period.from, to: period.to)
        // Like the Insights trend, only for a whole month, ending with it.
        let trend = period.isWholeMonth() ? allCategoryExpenses.monthlyTotals(endingWith: period.from, count: 6) : []
        let days = categoryExpenses.groupedByDay

        List {
            if !categoryExpenses.isEmpty {
                Section {
                    HStack(spacing: 12) {
                        CategoryBadge(category: category)
                        VStack(alignment: .leading, spacing: 2) {
                            Caption("Spent on \(categoryName)")
                            Text(categoryExpenses.total.euros)
                                .font(.money(.title, prominent: true))
                                .minimumScaleFactor(0.6)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(count(categoryExpenses.count))
                            .font(.caption)
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .padding(.vertical, 4)
                }
                .ledgerRows()
            }

            if trend.contains(where: { $0.total > 0 }) {
                Section {
                    SpendingTrend(months: trend)
                }
                .ledgerRows()
            }

            ForEach(days) { day in
                Section {
                    ForEach(day.expenses) { expense in
                        ExpenseRow(expense: expense, category: category, showsDate: false, showsCategory: false)
                            .editDeleteSwipeActions(
                                edit: { editExpense(expense) },
                                delete: { delete(expense) }
                            )
                    }
                } header: {
                    DayHeader(date: day.date, total: day.expenses.total.euros)
                }
                .ledgerRows()
            }
        }
        .ledgerPage()
        .overlay {
            if categoryExpenses.isEmpty {
                ContentUnavailableView(
                    "No \(categoryName) expenses",
                    systemImage: category?.symbolName ?? ExpenseCategory.defaultIcon,
                    description: Text("Nothing was spent on \(categoryName) in this period")
                )
            }
        }
        .navigationTitle(categoryName)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .top, spacing: 0) {
            PeriodBar(period: $period)
                .background(.ultraThinMaterial)
        }
    }

    private func count(_ count: Int) -> String {
        count == 1 ? "1 expense" : "\(count) expenses"
    }
}
