import Charts
import SwiftUI

/// Where the money went in the period, by category. Categories are managed from here too.
struct InsightsView: View {
    @State private var isManagingCategories = false

    let expenses: [Expense]
    let categoriesByName: [String: ExpenseCategory]
    @Binding var period: Period
    let today: Date
    let addExpense: () -> Void
    let editExpense: (Expense) -> Void

    var body: some View {
        let periodExpenses = expenses.within(from: period.from, to: period.to)
        let total = periodExpenses.total
        let totals = periodExpenses.categoryTotals
        // Category budgets are monthly, so a custom range shows none.
        let showsBudgets = period.isWholeMonth()

        NavigationStack {
            List {
                if !totals.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Caption("Total spent")
                                Text(total.euros)
                                    .font(.system(.largeTitle, weight: .bold).monospacedDigit())
                                    .minimumScaleFactor(0.5)
                                    .lineLimit(1)
                            }
                            CategoryShareBar(totals: totals, categoriesByName: categoriesByName)
                        }
                        .padding(.vertical, 6)
                    }
                    .ledgerRows()

                    if showsBudgets {
                        Section {
                            SpendingTrend(months: expenses.monthlyTotals(endingWith: period.from, count: 6))
                        }
                        .ledgerRows()

                        let comparison = CategoryComparison(expenses: expenses, month: period, at: today)
                        if !comparison.rows.isEmpty {
                            CategoryComparisonSection(comparison: comparison, categoriesByName: categoriesByName)
                        }
                    }

                    Section {
                        ForEach(totals) { row in
                            NavigationLink(value: row.categoryName) {
                                let category = categoriesByName[row.categoryName]
                                CategoryRow(row: row, category: category, total: total, budget: showsBudgets ? category?.monthlyBudget : nil)
                            }
                        }
                    } header: {
                        Text("By category")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)
                            .textCase(nil)
                    }
                    .ledgerRows()
                }
            }
            .ledgerPage()
            .overlay {
                if totals.isEmpty {
                    ContentUnavailableView(
                        "Nothing to show",
                        systemImage: "chart.pie",
                        description: Text("Add an expense in this period to see where your money goes")
                    )
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: String.self) { categoryName in
                CategoryHistoryView(
                    categoryName: categoryName,
                    category: categoriesByName[categoryName],
                    expenses: expenses,
                    period: $period,
                    editExpense: editExpense
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Categories", systemImage: "tag") {
                        isManagingCategories = true
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                PeriodBar(period: $period)
                    .background(.ultraThinMaterial)
            }
            .addExpenseButton(action: addExpense)
            .sheet(isPresented: $isManagingCategories) {
                CategoriesView()
                    .ledgerSheet()
            }
        }
    }
}

private struct CategoryRow: View {
    let row: CategoryTotal
    let category: ExpenseCategory?
    let total: Decimal
    /// The category's monthly budget, when the period is a month.
    let budget: Decimal?

    private var share: Double {
        guard total > 0 else { return 0 }
        return (row.subtotal / total).doubleValue
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: category)
            VStack(spacing: 6) {
                HStack {
                    Text(row.categoryName)
                    Spacer()
                    Text(row.subtotal.euros)
                        .font(.money(.body))
                }
                HStack(spacing: 8) {
                    ProgressView(value: share)
                        .tint(category?.color ?? .gray)
                        .accessibilityHidden(true)
                    Text("\(Int((share * 100).rounded()))%")
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                        .monospacedDigit()
                        .frame(minWidth: 36, alignment: .trailing)
                }
                if let budget {
                    let left = budget - row.subtotal
                    Text(left < 0 ? "\((-left).euros) over the \(budget.euros) budget" : "\(left.euros) left of \(budget.euros)")
                        .font(.caption)
                        .foregroundStyle(left < 0 ? Color.negative : Color.inkSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// Which categories grew or shrank since last month, biggest change first. Each row's bars share one
/// scale: this month in the category's color, and last month faded underneath.
private struct CategoryComparisonSection: View {
    let comparison: CategoryComparison
    let categoriesByName: [String: ExpenseCategory]

    var body: some View {
        let scale = comparison.rows.map { Swift.max($0.current, $0.previous) }.max() ?? 0

        Section {
            ForEach(comparison.rows) { row in
                NavigationLink(value: row.categoryName) {
                    CategoryChangeRow(row: row, category: categoriesByName[row.categoryName], scale: scale)
                }
            }
        } header: {
            Text("Compared with \(comparison.previousMonth.formatted(.dateTime.month(.wide)))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
                .textCase(nil)
        } footer: {
            if let day = comparison.lastComparedDay {
                let later = comparison.datedLater > 0 ? " \(comparison.datedLater.euros) dated later this month isn't counted yet." : ""
                Text("Up to the same day last month, \(lastDay(day).formatted(.dateTime.day().month(.wide))). The whole month came to \(comparison.previousFullTotal.euros).\(later)")
            }
        }
        .ledgerRows()
    }

    /// The same day last month, or its last day when it was shorter.
    private func lastDay(_ day: Int) -> Date {
        let calendar = Calendar.current
        let length = calendar.range(of: .day, in: .month, for: comparison.previousMonth)?.count ?? day
        return calendar.date(byAdding: .day, value: Swift.min(day, length) - 1, to: comparison.previousMonth) ?? comparison.previousMonth
    }
}

private struct CategoryChangeRow: View {
    let row: CategoryChange
    let category: ExpenseCategory?
    let scale: Decimal

    private func fraction(_ amount: Decimal) -> Double {
        scale > 0 ? (amount / scale).doubleValue : 0
    }

    private var accessibilityText: String {
        let direction = if row.change > 0 { "up \(row.change.euros)" } else if row.change < 0 { "down \((-row.change).euros)" } else { "same" }
        return "\(row.categoryName), \(row.current.euros) this month, \(row.previous.euros) last month, \(direction)\(row.isNew ? ", new" : "")"
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: category)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(row.categoryName)
                    Spacer()
                    ChangeTag(label: row.changeLabel, change: row.change)
                }
                ComparisonBar(fraction: fraction(row.current), color: category?.color ?? .gray, amount: row.current)
                ComparisonBar(fraction: fraction(row.previous), color: Color.chartMuted.opacity(0.5), amount: row.previous)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }
}

/// How a category moved against last month, as a small tag: orange when spending went up, green when
/// it went down, plain when it held.
private struct ChangeTag: View {
    let label: String
    let change: Decimal

    var body: some View {
        let color: Color = change > 0 ? .accent : change < 0 ? .positive : .inkSecondary
        Text(label)
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            // An outline rather than a tinted fill: text on its own tint was too faint to read.
            .overlay { Capsule().strokeBorder(color.opacity(0.5), lineWidth: 1) }
    }
}

private struct ComparisonBar: View {
    let fraction: Double
    let color: Color
    let amount: Decimal

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { proxy in
                Capsule()
                    .fill(color)
                    .frame(width: Swift.max(fraction > 0 ? 4 : 0, proxy.size.width * fraction))
            }
            .frame(height: 6)
            Text(amount.euros)
                .font(.caption.monospacedDigit())
                .foregroundStyle(Color.inkSecondary)
                .frame(minWidth: 72, alignment: .trailing)
        }
    }
}

/// Spending in the six months up to the one shown, to see how it compares. Tapping a bar shows its total.
struct SpendingTrend: View {
    /// The month in focus, in the sunrise colours.
    private static let focusGradient = LinearGradient(colors: [Color(hex: 0xFF6B3D), Color(hex: 0x9A5CFF)], startPoint: .top, endPoint: .bottom)

    let months: [MonthTotal]
    @State private var selection: Date?

    var body: some View {
        let focused = selection.flatMap { selected in
            months.first { Calendar.current.isDate($0.month, equalTo: selected, toGranularity: .month) }
        } ?? months.last
        // Months before the first spending are left out, so starting to track doesn't drag it down.
        let tracked = months.drop { $0.total == 0 }
        let average = tracked.isEmpty ? 0 : tracked.map(\.total).reduce(0, +) / Decimal(tracked.count)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Caption("Last 6 months")
                    if let focused {
                        Text("\(focused.total.euros) in \(focused.month.formatted(.dateTime.month(.wide)))")
                            .font(.money(.subheadline, prominent: true))
                            .contentTransition(.numericText())
                    }
                }
                Spacer()
                if tracked.count > 1 {
                    Text("Average \(average.roundedDown.euros)")
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                }
            }

            Chart {
                // A floor for the bars, so months with nothing spent still read as zero.
                RuleMark(y: .value("Nothing spent", 0))
                    .foregroundStyle(Color.hairline)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .accessibilityHidden(true)
                ForEach(months) { item in
                    BarMark(
                        x: .value("Month", item.month, unit: .month),
                        y: .value("Spent", item.total.doubleValue),
                        width: .ratio(0.5)
                    )
                    .cornerRadius(6)
                    .foregroundStyle(item.month == focused?.month ? AnyShapeStyle(Self.focusGradient) : AnyShapeStyle(Color.chartMuted.opacity(0.55)))
                    .accessibilityLabel(item.month.formatted(.dateTime.month(.wide).year()))
                    .accessibilityValue(item.total.euros)
                }
                if tracked.count > 1 {
                    RuleMark(y: .value("Average", average.doubleValue))
                        .foregroundStyle(Color.inkSecondary.opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .accessibilityHidden(true)
                }
            }
            .chartXSelection(value: $selection)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
                        .foregroundStyle(Color.inkSecondary)
                }
            }
            .frame(height: 120)
            .animation(.default, value: focused?.month)
        }
        .padding(.vertical, 6)
    }
}
