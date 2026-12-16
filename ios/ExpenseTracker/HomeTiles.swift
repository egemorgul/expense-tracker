import SwiftUI

// MARK: - Spending ring

/// One category's arc of the spending ring, as fractions of the whole turn.
struct RingSegment: Equatable {
    let categoryName: String
    let start: Double
    let end: Double
}

enum SpendingRing {
    /// Each category's share of the total, end to end around the ring, in the order given. The last
    /// one always ends at exactly 1, so rounding never leaves a gap.
    static func segments(_ totals: [CategoryTotal]) -> [RingSegment] {
        let sum = totals.reduce(Decimal.zero) { $0 + $1.subtotal }
        guard sum > 0 else { return [] }
        var start = 0.0
        return totals.enumerated().map { index, total in
            let end = index == totals.count - 1 ? 1 : start + (total.subtotal / sum).doubleValue
            defer { start = end }
            return RingSegment(categoryName: total.categoryName, start: start, end: end)
        }
    }
}

/// This month's spending as a ring in category colours, with the total beside it.
struct SpendingRingView: View {
    let total: Decimal
    let totals: [CategoryTotal]
    let categoriesByName: [String: ExpenseCategory]

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().stroke(Color.chartMuted.opacity(0.35), lineWidth: 9)
                ForEach(SpendingRing.segments(totals), id: \.categoryName) { segment in
                    Circle()
                        .trim(from: segment.start, to: segment.end)
                        .stroke(categoriesByName[segment.categoryName]?.color ?? CategoryColor.gray.color, style: StrokeStyle(lineWidth: 9, lineCap: .butt))
                        .rotationEffect(.degrees(-90))
                }
            }
            .frame(width: 52, height: 52)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Caption("Spent this month")
                Text(total.euros)
                    .font(.money(.title3, prominent: true))
                    .foregroundStyle(Color.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("across \(totals.count) \(totals.count == 1 ? "category" : "categories")")
                    .font(.caption)
                    .foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(Color.inkSecondary)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Colour tiles

/// A solid colour tile, Home's loudest surface. Its shadow is a glow in its own colour.
private struct ColourTile: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(color, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: color.opacity(0.45), radius: 8, y: 4)
            .foregroundStyle(Color.onTile)
    }
}

/// Today's budget, on lilac. Tapping it edits the budget, as the budget card always has.
struct TodayTile: View {
    /// Nil when there's no budget.
    let status: BudgetStatus?
    let edit: () -> Void

    var body: some View {
        Group {
            if let status {
                BudgetCard(status: status, edit: edit, onTile: true)
            } else {
                Button(action: edit) {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.title3)
                            .accessibilityHidden(true)
                        Text("Set a budget")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .modifier(ColourTile(color: .budgetTile))
    }
}

/// The soonest unpaid bill, on orange. Tapping it opens the bill; with none, it offers to add one.
struct NextBillTile: View {
    let bill: Bill?
    let today: Date
    let open: (Bill) -> Void
    let add: () -> Void

    var body: some View {
        Group {
            if let bill {
                Button { open(bill) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Next bill")
                            .font(.subheadline.weight(.semibold))
                        Text(bill.amount.euros)
                            .font(.money(.title2, prominent: true))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text("\(bill.title) · \(dueText(days: bill.daysUntilDue(at: today)))")
                            .font(.caption.weight(.medium))
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityHint("Opens the bill")
            } else {
                Button(action: add) {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.title3)
                            .accessibilityHidden(true)
                        Text("Add a bill to pay later")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .modifier(ColourTile(color: .billTile))
    }

    private func dueText(days: Int) -> String {
        switch days {
        case ..<0: "overdue"
        case 0: "today"
        case 1: "tomorrow"
        default: "in \(days) days"
        }
    }
}

/// The two tiles side by side, or one above the other at the largest text sizes.
struct HomeTiles: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let budgetStatus: BudgetStatus?
    let nextBill: Bill?
    let today: Date
    let editBudget: () -> Void
    let openBill: (Bill) -> Void
    let addBill: () -> Void

    var body: some View {
        let layout = dynamicTypeSize >= .accessibility1
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            TodayTile(status: budgetStatus, edit: editBudget)
            NextBillTile(bill: nextBill, today: today, open: openBill, add: addBill)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
