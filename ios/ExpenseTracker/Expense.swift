import Foundation
import SwiftData
import SwiftUI

/// The raw values are stored, so a color's look can change but its name can't.
enum CategoryColor: String, CaseIterable {
    case orange, blue, pink, green, purple, red, gray, teal, yellow, indigo, brown, mint

    /// Light keeps the shade that reads on the light glass; dark is brighter so it reads on the dusk.
    var uiColor: UIColor {
        switch self {
        case .orange: UIColor(light: 0xC8650E, dark: 0xFF9F5A)
        case .blue: UIColor(light: 0x2F6FDB, dark: 0x7FA2FF)
        case .pink: UIColor(light: 0xD6457C, dark: 0xFF7FAE)
        case .green: UIColor(light: 0x2E9A57, dark: 0x5BD68A)
        case .purple: UIColor(light: 0x7D4FD8, dark: 0xB892FF)
        case .red: UIColor(light: 0xD2402F, dark: 0xFF7B6E)
        case .gray: UIColor(light: 0x84847E, dark: 0xA8A8A2)
        case .teal: UIColor(light: 0x15958A, dark: 0x3FD6C6)
        case .yellow: UIColor(light: 0x9A7600, dark: 0xF5C842)
        case .indigo: UIColor(light: 0x4C55D1, dark: 0x9AA2FF)
        case .brown: UIColor(light: 0x956640, dark: 0xD3A27A)
        case .mint: UIColor(light: 0x1F8E75, dark: 0x5FE3C2)
        }
    }

    var color: Color {
        Color(uiColor: uiColor)
    }

    /// Text and icons on a tile filled with this colour: white or ink, whichever stands out more.
    var labelOnFill: Color {
        let base = uiColor
        return Color(uiColor: UIColor { traits in
            let fill = base.resolvedColor(with: traits)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            fill.getRed(&r, green: &g, blue: &b, alpha: &a)
            func channel(_ c: CGFloat) -> CGFloat { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            let luminance = 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
            // Against white, (1.05) / (L + 0.05); against ink (luminance 0.0138), (L + 0.05) / 0.0638.
            return 1.05 / (luminance + 0.05) >= (luminance + 0.05) / 0.0638 ? .white : UIColor(hex: 0x1B1F2A)
        })
    }

    /// The wash behind a category's icon: light in light mode, a deep shade of the colour in dark.
    var iconTint: Color {
        let base = uiColor
        return Color(uiColor: UIColor { traits in
            base.resolvedColor(with: traits).withAlphaComponent(traits.userInterfaceStyle == .dark ? 0.28 : 0.16)
        })
    }
}

/// Line icons a category can use, from SF Symbols.
enum CategorySymbol {
    static let choices = [
        "fork.knife", "cup.and.saucer", "cart", "bag", "tshirt", "bus",
        "car", "fuelpump", "airplane", "house", "bolt", "phone",
        "doc.text", "cross.case", "heart", "dumbbell", "film", "gamecontroller",
        "book", "graduationcap", "gift", "pawprint", "wrench.and.screwdriver", "scissors",
        "creditcard", "banknote", "shippingbox", "tag",
    ]

    /// Categories saved before icons were symbols hold an emoji. These are the closest symbols.
    static let forEmoji = [
        "🍕": "fork.knife", "🍔": "fork.knife", "🍽️": "fork.knife", "☕": "cup.and.saucer", "☕️": "cup.and.saucer",
        "🛒": "cart", "🚌": "bus", "🚗": "car", "⛽": "fuelpump", "✈️": "airplane", "🏠": "house", "🏡": "house",
        "💡": "bolt", "📱": "phone", "📄": "doc.text", "🧾": "doc.text", "💊": "cross.case", "🏥": "cross.case",
        "❤️": "heart", "🏋️": "dumbbell", "🎬": "film", "🎮": "gamecontroller", "📚": "book", "📖": "book",
        "🎓": "graduationcap", "🎁": "gift", "🐶": "pawprint", "🐱": "pawprint", "🔧": "wrench.and.screwdriver",
        "💇": "scissors", "💳": "creditcard", "💶": "banknote", "💰": "banknote", "📦": "shippingbox",
        "🛍️": "bag", "👕": "tshirt", "🏷️": "tag",
    ]
}

/// Expenses refer to a category by name, so a category can't be renamed without updating them.
@Model
final class ExpenseCategory {
    static let defaultIcon = "tag"

    var name: String
    var icon: String
    var colorName: String
    var sortOrder: Int
    /// How much the user means to spend on it each calendar month. Nil when it has no budget.
    var monthlyBudget: Decimal?

    init(name: String, icon: String, color: CategoryColor, sortOrder: Int) {
        self.name = name
        self.icon = icon
        self.colorName = color.rawValue
        self.sortOrder = sortOrder
    }

    var color: Color {
        (CategoryColor(rawValue: colorName) ?? .gray).color
    }

    /// `icon` holds a symbol name, or an emoji on categories saved before icons were symbols.
    var symbolName: String {
        if CategorySymbol.choices.contains(icon) || UIImage(systemName: icon) != nil { return icon }
        return CategorySymbol.forEmoji[icon] ?? Self.defaultIcon
    }

    /// The category list is never empty after the first launch, because the last one can't be deleted.
    static func seedDefaultsIfNeeded(in context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<ExpenseCategory>()) == 0 else { return }
        let defaults: [(String, String, CategoryColor)] = [
            ("Food", "fork.knife", .orange),
            ("Transport", "bus", .blue),
            ("Shopping", "bag", .pink),
            ("Health", "cross.case", .green),
            ("Entertainment", "film", .purple),
            ("Bills", "doc.text", .red),
            ("Other", "shippingbox", .gray),
        ]
        for (index, category) in defaults.enumerated() {
            context.insert(ExpenseCategory(name: category.0, icon: category.1, color: category.2, sortOrder: index))
        }
        try context.save()
    }
}

extension Array where Element == ExpenseCategory {
    var byName: [String: ExpenseCategory] {
        Dictionary(map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func containsName(_ name: String) -> Bool {
        contains { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// A color no other category has while any are left.
    var nextColor: CategoryColor {
        let usedColors = Set(map(\.colorName))
        let palette = CategoryColor.allCases
        return palette.first { !usedColors.contains($0.rawValue) } ?? palette[count % palette.count]
    }

    /// Appends to the end of the list, in `nextColor`.
    func makeCategory(name: String, icon: String) -> ExpenseCategory {
        ExpenseCategory(name: name, icon: icon, color: nextColor, sortOrder: (map(\.sortOrder).max() ?? -1) + 1)
    }
}

@Model
final class Expense {
    var amount: Decimal
    var categoryName: String
    var note: String
    var date: Date
    /// Nil on expenses saved before an account could be chosen. They came out of the main balance.
    var accountName: String?

    init(amount: Decimal, categoryName: String, note: String, date: Date, account: BalanceAccount = .main) {
        self.amount = amount
        self.categoryName = categoryName
        self.note = note
        self.date = date
        self.accountName = account.rawValue
    }

    var account: BalanceAccount {
        accountName.flatMap(BalanceAccount.init(rawValue:)) ?? .main
    }
}

struct CategoryTotal: Identifiable {
    let categoryName: String
    let subtotal: Decimal

    var id: String { categoryName }
}

struct MonthTotal: Identifiable, Equatable {
    /// The month's first moment.
    let month: Date
    let total: Decimal

    var id: Date { month }
}

struct ExpenseDay: Identifiable {
    let date: Date
    let expenses: [Expense]

    var id: Date { date }
}

extension Array where Element == Expense {
    /// Latest day first, keeping the order of the expenses within each day.
    func groupedByDay(calendar: Calendar) -> [ExpenseDay] {
        Dictionary(grouping: self) { calendar.startOfDay(for: $0.date) }
            .map { ExpenseDay(date: $0.key, expenses: $0.value) }
            .sorted { $0.date > $1.date }
    }

    var groupedByDay: [ExpenseDay] {
        groupedByDay(calendar: .current)
    }

    /// Includes the whole of both the first and the last day.
    func within(from: Date, to: Date, calendar: Calendar = .current) -> [Expense] {
        guard let days = calendar.wholeDays(from: from, to: to) else { return [] }
        return filter { days.contains($0.date) }
    }

    var total: Decimal {
        reduce(0) { $0 + $1.amount }
    }

    /// The `count` calendar months ending with the one containing `date`, oldest first. Months with
    /// nothing spent are included, at zero.
    func monthlyTotals(endingWith date: Date, count: Int, calendar: Calendar = .current) -> [MonthTotal] {
        guard let last = calendar.dateInterval(of: .month, for: date)?.start else { return [] }
        return (0..<count).reversed().compactMap { monthsBack in
            guard let start = calendar.date(byAdding: .month, value: -monthsBack, to: last),
                  let month = calendar.dateInterval(of: .month, for: start) else { return nil }
            let spent = filter { $0.date >= month.start && $0.date < month.end }
            return MonthTotal(month: month.start, total: spent.total)
        }
    }

    /// Largest subtotal first.
    var categoryTotals: [CategoryTotal] {
        Dictionary(grouping: self, by: \.categoryName)
            .map { CategoryTotal(categoryName: $0.key, subtotal: $0.value.total) }
            .sorted { $0.subtotal > $1.subtotal }
    }
}

extension Calendar {
    func wholeDays(from: Date, to: Date) -> Range<Date>? {
        let start = startOfDay(for: from)
        guard let end = date(byAdding: .day, value: 1, to: startOfDay(for: to)), start < end else { return nil }
        return start..<end
    }
}

extension Decimal {
    /// Always shows the sign, except on zero.
    var signedEuros: String {
        formatted(.currency(code: "EUR").sign(strategy: .always(showZero: false)))
    }

    /// The amount as a form shows it for editing, with the region's decimal separator and no grouping,
    /// so "25.21" reads "25,21" on a comma region and still reads back through `init(amountInput:)`.
    func amountInputText(locale: Locale = .current) -> String {
        // Plain Latin digits, as `init(amountInput:)` reads them, with a comma only where the region uses one.
        let plain = "\(self)"
        return locale.decimalSeparator == "," ? plain.replacingOccurrences(of: ".", with: ",") : plain
    }

    /// Reads a typed amount with either "." or "," as the decimal separator, whatever the device
    /// region. Anything with more than two decimals, like "1.250", is rejected as ambiguous.
    init?(amountInput: String) {
        let normalized = amountInput
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
        guard normalized.wholeMatch(of: /\d+\.?\d{0,2}|\.\d{1,2}/) != nil else { return nil }
        self.init(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
    }
}
