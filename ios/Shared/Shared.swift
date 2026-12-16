import Foundation
import SwiftUI

// Used by both the app and its widgets.

enum BalanceAccount: String, CaseIterable, Identifiable, Codable {
    /// The raw value is stored in existing data, so it stays "spending".
    case main = "spending"
    case savings
    case cash

    var id: String { rawValue }

    var title: String {
        switch self {
        case .main: "Main"
        case .savings: "Savings"
        case .cash: "Cash"
        }
    }
}

enum WidgetLink {
    static let addExpense = URL(string: "expensetracker://add-expense")!
}

/// A copy of the balances for the widget to read. The app writes it whenever a balance changes, so
/// the expense store itself never has to be shared or moved.
struct WidgetSnapshot: Codable, Equatable {
    static let appGroup = "group.com.egemorgul.ExpenseTracker"
    private static let key = "balances"

    private var amounts: [String: Decimal]

    init(amounts: [BalanceAccount: Decimal]) {
        self.amounts = Dictionary(uniqueKeysWithValues: amounts.map { ($0.key.rawValue, $0.value) })
    }

    subscript(account: BalanceAccount) -> Decimal {
        amounts[account.rawValue, default: 0]
    }

    /// Nil until the app has run once.
    static func load(from defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) -> WidgetSnapshot? {
        defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(WidgetSnapshot.self, from: $0) }
    }

    func save(to defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults?.set(data, forKey: Self.key)
    }
}

extension Font {
    /// Money is set in the system sans with even-width figures, so amounts line up like a ledger's
    /// columns and don't jump around as they change.
    static func money(_ style: Font.TextStyle, prominent: Bool = false) -> Font {
        .system(style, weight: prominent ? .semibold : .regular).monospacedDigit()
    }
}

extension Decimal {
    var euros: String {
        formatted(.currency(code: "EUR"))
    }
}

/// The Sunrise + Market palette. Pages are a soft gradient, cards are glass on top of it, and colour
/// comes from two tiles on Home, the orange accent and the category colours. Green is only for money
/// coming in. `PaletteContrastTests` checks every text colour against the glass and the tiles.
extension Color {
    /// The solid stand-in for the gradient, for bars and anywhere a gradient can't go. It's the
    /// gradient's first stop, so a bar in it runs straight into the page.
    static let paper = Color(uiColor: .paper)
    static let pageGradient = UIColor.pageGradient.map { Color(uiColor: $0) }
    /// Glass, as a solid colour: under Reduce Transparency, and wherever glass can't be drawn.
    static let card = Color(uiColor: .card)
    static let glassFill = Color(uiColor: .glassFill)
    static let glassEdge = Color(uiColor: .glassEdge)
    static let ink = Color(uiColor: .ink)
    /// Supporting text. Passes 4.5:1 on glass.
    static let inkSecondary = Color(uiColor: .inkSecondary)
    static let hairline = Color(light: 0xE6DFEA, dark: 0x3A3260)
    /// Chart marks behind the one in focus. Passes 3:1 on glass.
    static let chartMuted = Color(light: 0x7E7A92, dark: 0x8C86A8)

    /// Tabs, links, buttons, toggles and progress.
    static let accent = Color(uiColor: .accent)
    /// Money coming in, and only that.
    static let positive = Color(uiColor: .positive)
    static let negative = Color(uiColor: .negative)
    static let negativeOnTile = Color(uiColor: .negativeOnTile)

    /// Home's two colour tiles, and the text on them.
    static let budgetTile = Color(uiColor: .budgetTile)
    static let billTile = Color(uiColor: .billTile)
    static let onTile = Color(uiColor: .onTile)
    /// Text on an ink-filled button, like Add expense and Pay.
    static let onInk = Color(light: 0xFFFFFF, dark: 0x1B1A2E)

    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    private init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor(light: light, dark: dark))
    }
}

extension UIColor {
    static let pageGradient = [
        UIColor(light: 0xFFCFB4, dark: 0x3A1F3F),
        UIColor(light: 0xFCD9EC, dark: 0x241A45),
        UIColor(light: 0xD3E3FF, dark: 0x14244A),
        UIColor(light: 0xD9F6EA, dark: 0x0F2F33),
    ]
    static let paper = pageGradient[0]
    static let card = UIColor(light: 0xFFFFFF, dark: 0x2A2150)
    static let glassFill = UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor.white.withAlphaComponent(0.66) }
    static let glassEdge = UIColor { $0.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.14) : UIColor.white.withAlphaComponent(0.95) }
    static let ink = UIColor(light: 0x1B1F2A, dark: 0xF3F1FA)
    static let inkSecondary = UIColor(light: 0x4E5262, dark: 0xB9B5CC)
    static let accent = UIColor(light: 0xA8380A, dark: 0xFF8A5C)
    static let positive = UIColor(light: 0x17704F, dark: 0x6FF0C0)
    static let negative = UIColor(light: 0xB42318, dark: 0xFF9488)
    /// Over-budget red on the lilac tile, deeper in light and paler in dark than `negative`.
    static let negativeOnTile = UIColor(light: 0x7A1810, dark: 0xFFB3AA)
    static let budgetTile = UIColor(light: 0xB9A2FF, dark: 0x4B32B8)
    static let billTile = UIColor(light: 0xFF8A5C, dark: 0xB8441A)
    static let onTile = UIColor(light: 0x1B1F2A, dark: 0xFFFFFF)

    convenience init(light: UInt32, dark: UInt32) {
        self.init { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// The logo: two entries, the rule under them, and the total in the accent. Its proportions match
/// `Branding/ledger-app-icon.svg` without the icon's background.
struct LedgerMark: View {
    var entries = Color.ink
    var total = Color.accent

    var body: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / 100
            VStack(alignment: .leading, spacing: 0) {
                Capsule().fill(entries).frame(width: 72 * unit, height: 12 * unit)
                Spacer(minLength: 0)
                Capsule().fill(entries).frame(width: 50 * unit, height: 12 * unit)
                Spacer(minLength: 0)
                Capsule().fill(entries.opacity(0.4)).frame(width: 100 * unit, height: 4 * unit)
                Spacer(minLength: 0)
                Capsule().fill(total).frame(width: 60 * unit, height: 12 * unit)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .aspectRatio(100 / 80, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
