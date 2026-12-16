import Foundation
import SwiftData
import SwiftUI

/// The raw values are stored, so a color's look can change but its name can't.
enum CategoryColor: String, CaseIterable {
    case orange, blue, pink, green, purple, red, gray, teal, yellow, indigo, brown, mint

    var color: Color {
        switch self {
        case .orange: Color(hex: 0xE07A1F)
        case .blue: Color(hex: 0x2F6FDB)
        case .pink: Color(hex: 0xD6457C)
        case .green: Color(hex: 0x2E9A57)
        case .purple: Color(hex: 0x7D4FD8)
        case .red: Color(hex: 0xD2402F)
        case .gray: Color(hex: 0x84847E)
        case .teal: Color(hex: 0x15958A)
        case .yellow: Color(hex: 0xC99A06)
        case .indigo: Color(hex: 0x4C55D1)
        case .brown: Color(hex: 0x956640)
        case .mint: Color(hex: 0x36AE92)
        }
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
