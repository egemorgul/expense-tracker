import Charts
import SwiftUI

extension Date {
    /// The heading for a day in a list of transactions.
    var dayTitle: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) { return "Today" }
        if calendar.isDateInYesterday(self) { return "Yesterday" }
        return formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}

/// Opens a form on one model with `sheet(item:)`. A model's own id changes when it's first saved, a
/// few seconds after being added. Using that id would rebuild an open form and lose what was typed.
struct EditRequest<Model>: Identifiable {
    let id = UUID()
    let model: Model

    init(_ model: Model) {
        self.model = model
    }
}

enum LedgerAppearance {
    /// Bars can only be fully restyled through UIKit, so this runs once when the app starts.
    static func apply() {
        // Frosted, so the gradient shows through and a scrolled page blurs under the status bar.
        let navigation = UINavigationBarAppearance()
        navigation.configureWithDefaultBackground()
        navigation.shadowColor = .clear
        navigation.titleTextAttributes = [.foregroundColor: UIColor.ink, .font: font(.headline, weight: .semibold)]
        navigation.largeTitleTextAttributes = [.foregroundColor: UIColor.ink, .font: font(.largeTitle, weight: .bold)]
        UINavigationBar.appearance().standardAppearance = navigation
        UINavigationBar.appearance().scrollEdgeAppearance = navigation
        UINavigationBar.appearance().compactAppearance = navigation

        // The system bar, translucent over the gradient. iOS 26 floats it as glass on its own.
        let tabs = UITabBarAppearance()
        tabs.configureWithDefaultBackground()
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
    }

    private static func font(_ style: UIFont.TextStyle, weight: UIFont.Weight) -> UIFont {
        let size = UIFont.preferredFont(forTextStyle: style).pointSize
        return UIFontMetrics(forTextStyle: style).scaledFont(for: .systemFont(ofSize: size, weight: weight))
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    /// The screen's one primary action. Sits above the tab bar, within thumb reach, and the list
    /// scrolls clear of it.
    func addExpenseButton(action: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom) {
            Button(action: action) {
                Label("Add expense", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(Color.onInk)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 50)
                    .background(Color.ink, in: Capsule())
                    .shadow(color: Color.ink.opacity(0.35), radius: 12, y: 6)
            }
            .buttonStyle(PressableButtonStyle())
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    /// The gradient behind a list or form. Pair it with `ledgerRows()` on each section.
    func ledgerPage() -> some View {
        scrollContentBackground(.hidden)
            .background { PageBackground() }
    }

    /// Glass rows on the gradient.
    func ledgerRows() -> some View {
        listRowBackground(GlassRowBackground())
    }

    /// Sheets don't inherit these from the screen that opens them.
    func ledgerSheet() -> some View {
        tint(.accent)
            .foregroundStyle(Color.ink)
    }

    /// A glass card that sits straight on the page, outside a list section. Its corners match the list's
    /// own sections, which iOS 26 rounds much more than earlier versions.
    func ledgerCard(padding: CGFloat = 16) -> some View {
        let radius: CGFloat = if #available(iOS 26, *) { 26 } else { 24 }
        return self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(GlassBackground(cornerRadius: radius))
    }

    /// Clears a row's list styling, for cards laid out by hand inside a list.
    func bareRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    /// Shows an alert while `message` is set, and clears it when dismissed.
    func errorAlert(_ title: String, message: Binding<String?>) -> some View {
        alert(title, isPresented: Binding(
            get: { message.wrappedValue != nil },
            set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("OK") {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }

    /// Swipe right to edit a list row and left to delete it. A full swipe doesn't delete, so a row
    /// can't be lost to a slip of the thumb: the Delete button has to be tapped. Delete is declared here rather than with
    /// `onDelete`, because a row with custom swipe actions can lose the one `onDelete` provides.
    func editDeleteSwipeActions(edit: (() -> Void)?, delete: @escaping () -> Void) -> some View {
        swipeActions(edge: .leading) {
            if let edit {
                Button("Edit", systemImage: "pencil", action: edit)
                    .tint(.accent)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
        }
    }
}

/// The small label above a group of figures, like "Main balance".
struct Caption: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Color.inkSecondary)
    }
}

/// A day's heading in a list, with that day's total on the right.
struct DayHeader: View {
    let date: Date
    let total: String
    var totalColor = Color.inkSecondary

    var body: some View {
        HStack {
            Text(date.dayTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.ink)
            Spacer()
            Text(total)
                .font(.money(.subheadline))
                .foregroundStyle(totalColor)
        }
        .textCase(nil)
    }
}

/// A category's line icon in its color, which matches its part of the spending charts.
struct CategoryBadge: View {
    let category: ExpenseCategory?

    var body: some View {
        let categoryColor = category.flatMap { CategoryColor(rawValue: $0.colorName) } ?? .gray
        let color = categoryColor.color
        let tint = categoryColor.iconTint
        Image(systemName: category?.symbolName ?? ExpenseCategory.defaultIcon)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 34, height: 34)
            .background(tint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A neutral icon in the same place as a category badge, for rows that aren't expenses.
struct SymbolBadge: View {
    let systemName: String
    var color = Color.inkSecondary

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 34, height: 34)
            .background(Color.ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct ExpenseRow: View {
    let expense: Expense
    let category: ExpenseCategory?
    var showsDate = true
    /// Shows the amount as money going out, for lists that mix in income.
    var showsSign = false
    /// In a list of one category the name would repeat on every row, so the note leads instead.
    var showsCategory = true

    private var title: String {
        if !showsCategory, !expense.note.isEmpty { return expense.note }
        return expense.categoryName
    }

    private var meta: String {
        var parts: [String] = []
        if showsDate { parts.append(expense.date.formatted(date: .abbreviated, time: .omitted)) }
        if expense.account != .main { parts.append("from \(expense.account.title)") }
        if showsCategory, !expense.note.isEmpty { parts.append(expense.note) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: category)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if !meta.isEmpty {
                    Text(meta)
                        .font(.caption)
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            Text(showsSign ? (-expense.amount).signedEuros : expense.amount.euros)
                .font(.money(.body))
        }
    }
}

/// Each category's share of the total as one bar, largest first.
struct CategoryShareBar: View {
    let totals: [CategoryTotal]
    let categoriesByName: [String: ExpenseCategory]

    var body: some View {
        Chart(totals) { row in
            BarMark(x: .value("Amount", row.subtotal.doubleValue), stacking: .normalized)
                .foregroundStyle(categoriesByName[row.categoryName]?.color ?? .gray)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .clipShape(Capsule())
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// The large amount at the top of a form, with a specific message once the input can't be read.
struct AmountField: View {
    @Binding var text: String
    @FocusState private var isFocused: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 48

    /// Laid out like every other amount in the app, which follows the region, like "0,00 €".
    private static let sample = Decimal(0).euros
    private static let symbolComesFirst = sample.hasPrefix("€")
    private static let placeholder = "0\(Locale.current.decimalSeparator ?? ".")00"

    private var symbol: some View {
        Text("€")
            .foregroundStyle(Color.inkSecondary)
            .accessibilityHidden(true)
    }

    private var isInvalid: Bool {
        !text.isEmpty && Decimal(amountInput: text) == nil
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                if Self.symbolComesFirst { symbol }
                // The field is as wide as its placeholder, so the placeholder goes once typing starts.
                // Otherwise a symbol after the amount, like "18 €", would sit apart from it.
                TextField(text.isEmpty ? Self.placeholder : "", text: $text)
                    .tint(.accent)
                    .keyboardType(.decimalPad)
                    .focused($isFocused)
                    .fixedSize()
                    .accessibilityLabel("Amount (€)")
                if !Self.symbolComesFirst { symbol }
            }
            .font(.system(size: size, weight: .semibold).monospacedDigit())

            if isInvalid {
                Label("Use at most two decimals, like 12.50", systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(Color.negative)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .listRowBackground(Color.clear)
        .onAppear { isFocused = true }
    }
}

// MARK: - Page and glass

/// The page: a soft diagonal gradient, sunrise in light mode and dusk in dark.
struct PageBackground: View {
    var body: some View {
        LinearGradient(colors: Color.pageGradient, startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}

/// A frosted card on the page, and a solid card when Reduce Transparency is on, so text never sits
/// on something busy.
struct GlassBackground: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background { fill(shape) }
            .overlay { shape.strokeBorder(Color.glassEdge, lineWidth: 1) }
            .shadow(
                color: colorScheme == .dark ? .black.opacity(0.35) : Color(hex: 0x503C8C).opacity(0.12),
                radius: 8, y: 4
            )
    }

    @ViewBuilder
    private func fill(_ shape: RoundedRectangle) -> some View {
        // A material rather than iOS 26's `glassEffect`: Liquid Glass melts neighbouring cards into
        // each other, which bridged Home's balance card and the tiles under it.
        if reduceTransparency {
            shape.fill(Color.card)
        } else {
            shape.fill(.ultraThinMaterial).overlay { shape.fill(Color.glassFill) }
        }
    }
}

/// A list row's glass. Rows can't carry a shadow of their own, so this is the fill only.
struct GlassRowBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if reduceTransparency {
            Color.card
        } else {
            Rectangle().fill(.ultraThinMaterial).overlay { Color.glassFill }
        }
    }
}
