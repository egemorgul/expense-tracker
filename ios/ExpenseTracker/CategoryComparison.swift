import Foundation

/// One category's spending in a month against the month before.
struct CategoryChange: Identifiable, Equatable {
    let categoryName: String
    let current: Decimal
    let previous: Decimal

    var id: String { categoryName }
    var change: Decimal { current - previous }
    /// Spent on this month, but not last month.
    var isNew: Bool { previous == 0 && current > 0 }

    /// The arrow already says which way, so the amount has no sign of its own.
    var changeLabel: String {
        if isNew { return "new" }
        if change > 0 { return "▲ \(change.euros)" }
        if change < 0 { return "▼ \((-change).euros)" }
        return "same"
    }
}

/// Which categories grew or shrank compared with the month before. While the month is still going,
/// it's compared with last month up to the same day, so a half-finished month isn't set against a
/// whole one. Past and future months are compared whole.
struct CategoryComparison: Equatable {
    /// The previous month's first moment.
    let previousMonth: Date
    /// The last day of the month that's compared, while the month is still going. Nil for whole months.
    let lastComparedDay: Int?
    /// Everything spent in the previous month, for context.
    let previousFullTotal: Decimal
    /// Spent this month on days still to come, which the month's total includes but "so far" doesn't.
    let datedLater: Decimal
    /// Biggest change first, leaving out categories with nothing in either month.
    let rows: [CategoryChange]

    init(expenses: [Expense], month: Period, at date: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: month.from)
        let previousStart = calendar.date(byAdding: .month, value: -1, to: start) ?? start
        let previousEnd = start
        let monthEnd = calendar.date(byAdding: .month, value: 1, to: start) ?? start

        var currentEnd = monthEnd
        var previousCutoff = previousEnd
        var lastComparedDay: Int?
        if date >= start, date < monthEnd {
            let today = calendar.startOfDay(for: date)
            currentEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? monthEnd
            let day = calendar.component(.day, from: today)
            let daysInPrevious = calendar.range(of: .day, in: .month, for: previousStart)?.count ?? day
            previousCutoff = calendar.date(byAdding: .day, value: min(day, daysInPrevious), to: previousStart) ?? previousEnd
            lastComparedDay = day
        }

        func totals(from: Date, to: Date) -> [String: Decimal] {
            Dictionary(grouping: expenses.filter { $0.date >= from && $0.date < to }, by: \.categoryName)
                .mapValues(\.total)
        }
        let current = totals(from: start, to: currentEnd)
        let previous = totals(from: previousStart, to: previousCutoff)

        self.previousMonth = previousStart
        self.lastComparedDay = lastComparedDay
        self.datedLater = expenses.filter { $0.date >= currentEnd && $0.date < monthEnd }.total
        self.previousFullTotal = expenses.filter { $0.date >= previousStart && $0.date < previousEnd }.total
        self.rows = Set(current.keys).union(previous.keys)
            .map { CategoryChange(categoryName: $0, current: current[$0, default: 0], previous: previous[$0, default: 0]) }
            .filter { $0.current != 0 || $0.previous != 0 }
            .sorted {
                let (left, right) = (abs($0.change), abs($1.change))
                return left != right ? left > right : $0.categoryName < $1.categoryName
            }
    }
}
