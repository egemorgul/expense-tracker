import UIKit
import XCTest
@testable import ExpenseTracker

/// Text and marks must stay readable on the gradient page, the glass cards and the colour tiles, in
/// light and dark. The numbers are WCAG AA: 4.5:1 for text, 3:1 for chart marks and large bold amounts.
final class PaletteContrastTests: XCTestCase {
    private let styles: [UIUserInterfaceStyle] = [.light, .dark]

    func testInkOnGlassOverEveryStop() {
        for style in styles {
            for stop in UIColor.pageGradient {
                let glass = glass(over: stop, style: style)
                assertContrast(.ink, on: glass, style: style, atLeast: 4.5, "ink")
                assertContrast(.inkSecondary, on: glass, style: style, atLeast: 4.5, "inkSecondary")
            }
        }
    }

    func testAccentOnGlass() {
        for style in styles {
            for stop in UIColor.pageGradient {
                assertContrast(.accent, on: glass(over: stop, style: style), style: style, atLeast: 4.5, "accent")
            }
        }
    }

    /// Section-header links and the quick-add button sit straight on the gradient, with no glass.
    func testAccentAndSecondaryTextOnBarePage() {
        for style in styles {
            for stop in UIColor.pageGradient {
                assertContrast(.accent, on: stop, style: style, atLeast: 4.5, "accent on page")
                assertContrast(.inkSecondary, on: stop, style: style, atLeast: 4.5, "inkSecondary on page")
            }
        }
    }

    func testPositiveAndNegativeOnGlass() {
        for style in styles {
            for stop in UIColor.pageGradient {
                let glass = glass(over: stop, style: style)
                assertContrast(.positive, on: glass, style: style, atLeast: 4.5, "positive")
                assertContrast(.negative, on: glass, style: style, atLeast: 4.5, "negative")
            }
        }
    }

    func testTextOnTiles() {
        for style in styles {
            assertContrast(.onTile, on: .budgetTile, style: style, atLeast: 4.5, "onTile on budgetTile")
            assertContrast(.onTile, on: .billTile, style: style, atLeast: 4.5, "onTile on billTile")
            // The over-budget amount can shrink below large-text size on the half-width tile.
            assertContrast(.negativeOnTile, on: .budgetTile, style: style, atLeast: 4.5, "negativeOnTile on budgetTile")
        }
    }

    func testCategoryColorsOnGlass() {
        for style in styles {
            for stop in UIColor.pageGradient {
                let glass = glass(over: stop, style: style)
                for category in CategoryColor.allCases {
                    assertContrast(category.uiColor, on: glass, style: style, atLeast: 3, "category \(category.rawValue)")
                }
            }
        }
    }

    func testLabelOnFilledCategoryIsTheStrongerOfWhiteAndInk() {
        for style in styles {
            for category in CategoryColor.allCases {
                let label = UIColor(category.labelOnFill)
                let chosen = contrast(label, category.uiColor, style: style)
                let best = max(contrast(.white, category.uiColor, style: style), contrast(UIColor(hex: 0x1B1F2A), category.uiColor, style: style))
                XCTAssertEqual(chosen, best, accuracy: 0.01, "\(category.rawValue) in \(style == .dark ? "dark" : "light")")
                XCTAssertGreaterThanOrEqual(chosen, 3, "\(category.rawValue) label")
            }
        }
    }

    // MARK: - Helpers

    private func assertContrast(_ foreground: UIColor, on background: UIColor, style: UIUserInterfaceStyle, atLeast minimum: Double, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let ratio = contrast(foreground, background, style: style)
        XCTAssertGreaterThanOrEqual(ratio, minimum, "\(name) is \(String(format: "%.2f", ratio)):1 in \(style == .dark ? "dark" : "light")", file: file, line: line)
    }

    private func rgba(_ color: UIColor, style: UIUserInterfaceStyle) -> (Double, Double, Double, Double) {
        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b, a)
    }

    /// The glass fill laid over one gradient stop, as the eye sees it.
    private func glass(over stop: UIColor, style: UIUserInterfaceStyle) -> UIColor {
        let (fr, fg, fb, fa) = rgba(.glassFill, style: style)
        let (sr, sg, sb, _) = rgba(stop, style: style)
        return UIColor(
            red: fr * fa + sr * (1 - fa),
            green: fg * fa + sg * (1 - fa),
            blue: fb * fa + sb * (1 - fa),
            alpha: 1
        )
    }

    private func luminance(_ color: UIColor, style: UIUserInterfaceStyle) -> Double {
        let (r, g, b, _) = rgba(color, style: style)
        func channel(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }

    private func contrast(_ a: UIColor, _ b: UIColor, style: UIUserInterfaceStyle) -> Double {
        let la = luminance(a, style: style), lb = luminance(b, style: style)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
}
