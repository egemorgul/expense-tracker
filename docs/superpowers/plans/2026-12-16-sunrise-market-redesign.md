# Sunrise + Market Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the flat "Ledger" look with the Sunrise + Market style (gradient pages, glass cards, colour tiles, category colour everywhere) in light and dark, without changing data or behaviour.

**Architecture:** Restyle in place. The palette in `Shared/Shared.swift` and the shared modifiers in `ExpenseTracker/Theme.swift` (`ledgerPage`, `ledgerRows`, `ledgerCard`, `ledgerSheet`, `addExpenseButton`, `LedgerAppearance`, `CategoryBadge`) carry most of the change to every screen; they keep their names. New pieces (spending ring, Home tiles, Activity summary) are small views inside the existing `List`s via `bareRow()`.

**Tech Stack:** SwiftUI, Swift Charts, SwiftData (untouched), WidgetKit, XCTest. iOS 17 minimum; `glassEffect` only behind `#available(iOS 26, *)`.

**Spec:** `docs/superpowers/specs/2026-12-16-sunrise-market-redesign-design.md`. Mockups: `.superpowers/brainstorm/45463-1797439644/content/mix-v1.html`, `mix-v2.html`.

## Global Constraints

- No change to any `@Model`, `Backup`, `StoreMigrationTests` schema, bundle ID, App Group or store location.
- `CategoryColor` raw values (`orange`, `blue`, … `mint`) never change; only how each looks.
- Every screen keeps an inline navigation title. Big headings are list content.
- Keep every visible label and accessibility identifier UI tests use (e.g. "Left to spend today", "Set a budget", "Add a bill to pay later", "across N categories", "Add expense", "Save"). If one must move, update its test in the same task.
- Deletes stay on `undoableDelete`, forms on `saveNow()`, sheets on `EditRequest`, Save stays in each form's toolbar.
- System `TabView` only; no custom tab bar.
- All text meets WCAG AA: 4.5:1 for body and caption text, 3:1 for bold amounts of 20 pt and up.
- **The owner commits.** Never run `git commit`. Each task ends by suggesting a commit message.
- Build/test from `ios/` (prefix `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` if `xcode-select -p` points at Command Line Tools):
  - Regenerate after adding files: `xcodegen generate`
  - Unit tests: `xcodebuild test -project ExpenseTracker.xcodeproj -scheme ExpenseTracker -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build/DerivedData -only-testing:ExpenseTrackerTests`
  - Full suite (~15 min, run in background): same without `-only-testing`.

## Review Focus

1. **Reduce Transparency on:** glass must turn into an opaque `Color.card` so text stays readable. Checked by screenshot in Task 2.
2. **Largest Dynamic Type sizes:** Home's Today / Next bill tiles stack into one column and amounts scale down rather than truncate. Checked by screenshot in Task 3.
3. **Negative and over-budget amounts:** `Color.negative` must stay readable on glass and on the lilac tile. Pinned by `PaletteContrastTests` in Task 1.
4. **Empty data** (no expenses, no budget, no bills): the ring shows an empty track and "across 0 categories", the tiles show "Set a budget" and "Add a bill to pay later". Pinned by `SpendingRingTests.testNoSpendingHasNoSegments` (Task 3) and the existing `ExpenseUITests` "across 0 categories" checks.
5. **iOS 17–25:** no `glassEffect`; the material fallback must compile and look right. Guarded by `#available` in Task 2; the device check in Task 6 covers the owner's iOS 26 phone.

---

### Task 0: Branch

- [ ] **Step 1:** Confirm `git status` is clean (the `polish-pass` work is committed and merged by the owner). If not, stop and ask.
- [ ] **Step 2:** `git switch main && git switch -c sunrise-redesign`

### Task 1: Palette

**Files:**
- Modify: `ios/Shared/Shared.swift` (the `Color` / `UIColor` palette)
- Modify: `ios/ExpenseTracker/Expense.swift` (`CategoryColor.color`)
- Modify: every `Color.brand` / `.brand` use (17 today, in `ExpenseTracker/`, `Shared/`, `ExpenseTrackerWidgets/`)
- Test: `ios/ExpenseTrackerTests/PaletteContrastTests.swift` (new)

**Interfaces:**
- Produces, light / dark hex:
  - `Color.ink` 0x1B1F2A / 0xF3F1FA; `UIColor.ink` the same
  - `Color.inkSecondary`: builder picks, must pass 4.5:1 on glass (test below)
  - `Color.accent` for tint, links, toggles, selected tab and budget progress. Fills can use 0xFF6B3D / 0xFF8A5C; if 0xFF6B3D fails 4.5:1 as link text on light glass, darken the light value until it passes.
  - `Color.positive` 0x1E8A62 / 0x6FF0C0, money in only
  - `Color.negative` stays 0xB42318 / 0xFF7B6E unless the test fails on the lilac tile
  - `Color.pageGradient: [Color]`: light 0xFFCFB4, 0xFCD9EC, 0xD3E3FF, 0xD9F6EA; dark 0x3A1F3F, 0x241A45, 0x14244A, 0x0F2F33
  - `UIColor.paper` / `Color.paper` = the first gradient stop (0xFFCFB4 / 0x3A1F3F), the solid stand-in for bars and widgets
  - `Color.card` = opaque fallback for glass: 0xFFFFFF / 0x2A2150
  - `Color.glassFill`: white at 0.66 / white at 0.08. `Color.glassEdge`: white at 0.95 / white at 0.14
  - `Color.budgetTile` 0xB9A2FF / 0x6B4FE0, `Color.billTile` 0xFF8A5C / 0xE2602F, and `Color.onTile` for text on them (dark ink in light; in dark, whichever passes the test)
  - `Color.hairline`, `Color.chartMuted`: rebalanced for glass, same roles
  - `Color.brand` and `Color.onBrand` removed. Each use becomes `accent` (tint, links, buttons, progress, Edit swipe) or `positive` (money in, positive amounts). `LedgerMark.total` becomes `accent`.
  - `CategoryColor.color` returns a light/dark pair. Light keeps today's hex; the builder picks dark values brighter than light so marks pass 3:1 on dark glass.
  - `CategoryColor.iconTint: Color` gives the icon background: the colour at 0.16 opacity in light, a deep shade (e.g. orange → 0x5A2E22, blue → 0x24346A) in dark.

- [ ] **Step 1: Write `PaletteContrastTests`.** It has a private `contrast(_ a: UIColor, _ b: UIColor, style: UIUserInterfaceStyle) -> Double` using WCAG relative luminance, and a private `glass(over: UIColor, style:) -> UIColor` that composites `glassFill` over a gradient stop. Tests, each run for `.light` and `.dark`:
  - `testInkOnGlassOverEveryStop`: `ink` ≥ 4.5 and `inkSecondary` ≥ 4.5 on `glass(over:)` for each `pageGradient` stop
  - `testAccentOnGlass`: `accent` ≥ 4.5 on glass over each stop
  - `testPositiveAndNegativeOnGlass`: both ≥ 4.5 over each stop
  - `testTextOnTiles`: `onTile` ≥ 4.5 on `budgetTile` and on `billTile`; `negative` ≥ 3.0 on `budgetTile`
  - `testCategoryColorsOnGlass`: every `CategoryColor.allCases` `.color` ≥ 3.0 on glass over each stop
- [ ] **Step 2:** `xcodegen generate`, run the unit tests, and confirm `PaletteContrastTests` fails to compile (the tokens don't exist).
- [ ] **Step 3:** Add the tokens above, replace every `brand` use, and adjust shades until the tests pass. Update the palette doc comment to describe Sunrise + Market.
- [ ] **Step 4:** Run the unit tests. Expect all of them to pass, including existing ones.
- [ ] **Step 5:** Suggest the commit message: `Add the Sunrise + Market palette`.

### Task 2: Shared surfaces

**Files:**
- Modify: `ios/ExpenseTracker/Theme.swift`, `ios/ExpenseTracker/ContentView.swift` (`.tint`)

**Interfaces:**
- Consumes: Task 1 tokens.
- Produces:
  - `struct PageBackground: View` draws `LinearGradient(colors: Color.pageGradient, startPoint: .topLeading, endPoint: .bottomTrailing)`, ignoring safe areas.
  - `struct GlassBackground: ViewModifier`, initialised with `cornerRadius: CGFloat`. On iOS 26 it uses `glassEffect` tinted with `glassFill`. On iOS 17–25 it uses `.ultraThinMaterial` under `glassFill`. With `accessibilityReduceTransparency`, it uses `Color.card`. Every case gets a 1 pt `glassEdge` stroke and a shadow (light: violet 0x503C8C at 0.5 opacity, radius ~15, y ~8; dark: black at 0.8).
  - `ledgerPage()` puts `PageBackground` behind the content.
  - `ledgerRows()` uses a clear row background plus glass on the section. If `List` can't put glass behind a whole section, use `listRowBackground` with the `glassFill` colour and `Color.card` under Reduce Transparency.
  - `ledgerCard(padding:)` uses `GlassBackground(cornerRadius: 26 on iOS 26, else 24)`.
  - `ledgerSheet()` adds `PageBackground` with `.tint(.accent)`.
  - `addExpenseButton` keeps the ink capsule and adds a soft shadow.
  - `LedgerAppearance.apply()`: the nav bar background is `UIColor.paper` with no shadow, so it blends into the gradient's top. The tab bar uses `configureWithDefaultBackground()` with an accent tint, and no custom bar.
  - `CategoryBadge` is 34 pt with corner radius 11 on `CategoryColor.iconTint`. `SymbolBadge` follows suit with an ink-tint background.
  - Home's smaller pieces: the Apple Pay suggestion's "Record" button (`PaymentSuggestionViews.swift`) becomes an ink-filled capsule. Quick-add chips (`QuickExpenseViews.swift`) become glass capsules.

- [ ] **Step 1:** Implement the above. No unit tests: these are visual.
- [ ] **Step 2:** Build, then run the unit tests. Expect them to pass.
- [ ] **Step 3:** Screenshot Home, Activity, Insights and the Add expense sheet in the simulator in light and dark, using the iOS Simulator tool with the `-uiTesting` launch argument and seeded data. Compare against the mockups.
- [ ] **Step 4:** Screenshot Home with Reduce Transparency on (Simulator → Settings → Accessibility → Display & Text Size). Expect opaque cards and readable text.
- [ ] **Step 5:** Run the full UI suite in the background. Expect the same pass/fail as on `main`. Re-run any failure on its own before trusting it.
- [ ] **Step 6:** Suggest the commit message: `Restyle shared surfaces as gradient pages and glass cards`.

### Task 3: Home tiles and spending ring

**Files:**
- Create: `ios/ExpenseTracker/HomeTiles.swift`
- Modify: `ios/ExpenseTracker/HomeView.swift`, `ios/ExpenseTracker/BudgetViews.swift` (only if `BudgetCard`'s content is reused)
- Test: `ios/ExpenseTrackerTests/SpendingRingTests.swift` (new)

**Interfaces:**
- Consumes: Task 1 tokens and Task 2 `ledgerCard`; the existing `CategoryTotal`, `BudgetStatus`, `Bill`, and `[Expense].within(from:to:)`, `.total` and `.categoryTotals`.
- Produces:
  - `struct RingSegment: Equatable { let categoryName: String; let start: Double; let end: Double }`
  - `enum SpendingRing { static func segments(_ totals: [CategoryTotal]) -> [RingSegment] }`: fractions of 0…1 in the order given (largest first, as `categoryTotals` already returns), with the last `end == 1`.
  - `struct SpendingRingView: View` takes `(total: Decimal, totals: [CategoryTotal], categoriesByName: [String: ExpenseCategory])`. It draws a 76 pt ring of trimmed circles in category colours over a muted track, with the month total in the middle.
  - `struct TodayTile: View` takes `(status: BudgetStatus?, edit: () -> Void)` on `budgetTile`. Active shows "Left to spend today" with the amount and a progress bar; upcoming and ended show the same text as `BudgetCard`; nil shows "Set a budget". Tapping calls `edit`.
  - `struct NextBillTile: View` takes `(bill: Bill?, today: Date, open: (Bill) -> Void, add: () -> Void)` on `billTile`. With a bill it shows "Next bill", the amount and "<name> · in N days"; with none it shows "Add a bill to pay later" and calls `add`.

- [ ] **Step 1: Write `SpendingRingTests`:**
  - `testSegmentsFollowShares`: totals Food 30 and Travel 10 give `[("Food", 0, 0.75), ("Travel", 0.75, 1)]`
  - `testSingleCategoryFillsRing`: one category gives `start 0, end 1`
  - `testNoSpendingHasNoSegments`: `[]` gives `[]`
- [ ] **Step 2:** `xcodegen generate` and run. Expect a compile failure.
- [ ] **Step 3:** Implement `SpendingRing.segments` and make the tests pass.
- [ ] **Step 4: Rebuild Home's order:**
  1. The date heading.
  2. A grid: the main balance card on `ledgerCard`, keeping the overdrawn label, History, "after upcoming bills", Add money and Move money, with `SpendingRingView` beside the amount. The ring's label keeps "Spent this month" and "across N categories", and tapping the ring calls `showInsights`. Below it, `TodayTile` and `NextBillTile` side by side, stacked vertically when `dynamicTypeSize >= .accessibility1`.
  3. The Savings / Cash account tiles.
  4. Payment suggestions, quick adds, the backup reminder, the Upcoming bills list and Recent, all unchanged.

  Remove `BudgetSection` and `MonthSummary` from Home, since the tiles and ring replace them. `NextBillTile.open` calls `sheet = .editBill(EditRequest(bill))`.
- [ ] **Step 5:** Run the unit tests. Run `BudgetUITests`, `BillUITests`, `ExpenseUITests` and `BalanceUITests` on their own (`-only-testing:ExpenseTrackerUITests/<Suite>`). Expect them to pass. Fix any query that broke because the view moved, never by removing an assertion.
- [ ] **Step 6:** Screenshot Home in light and dark with data, with empty data, and at accessibility XXXL (launch argument `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL`).
- [ ] **Step 7:** Suggest the commit message: `Lay out Home as balance, ring and colour tiles`.

### Task 4: Activity summary and Insights styling

**Files:**
- Modify: `ios/ExpenseTracker/ActivityView.swift`, `ios/ExpenseTracker/InsightsView.swift`
- Create: `ios/ExpenseTracker/ActivitySummary.swift`
- Test: `ios/ExpenseTrackerTests/ActivitySummaryTests.swift` (new)

**Interfaces:**
- Produces: `struct ActivitySummary: Equatable { let spent: Decimal; let income: Decimal; init(expenses: [Expense], entries: [BalanceEntry], period: Period) }`. `spent` is the period's expenses; `income` counts only entries where `countsAsIncome` (no transfers or starting balances).

- [ ] **Step 1: Write `ActivitySummaryTests`:**
  - `testSumsPeriodOnly`: expenses inside and outside the period; only the inside ones count
  - `testIncomeSkipsTransfersAndStartingBalance`: a €850 income entry, a transfer and a starting balance give `income == 850`
- [ ] **Step 2:** Run. Expect a compile failure.
- [ ] **Step 3:** Implement and make the tests pass.
- [ ] **Step 4: Activity:** add a bare row of two glass cards under the filter: "Spent" with `spent.euros`, and "Income" with `income.signedEuros` in `positive`. Hide the row while searching. The filter `Picker` stays segmented, tinted with the accent.
- [ ] **Step 5: Insights:** the period total sits on a glass card. In the six-month chart, the focused month's bar uses a `LinearGradient` from 0xFF6B3D to 0x9A5CFF, earlier months use `chartMuted`, and the average rule is dashed. Category rows keep their content. Comparison changes use small capsule tags: up gets an orange tint with dark orange text, down gets a `positive` tint. Tag text must pass 4.5:1, checked by eye against the Task 1 values.
- [ ] **Step 6:** Run the unit tests plus `InsightsUITests` and `ExpenseUITests`. Expect them to pass. Screenshot both screens in light and dark.
- [ ] **Step 7:** Suggest the commit message: `Restyle Activity and Insights, add Activity's period summary`.

### Task 5: Forms

**Files:**
- Modify: `ios/ExpenseTracker/ExpenseFormView.swift` (`CategoryPicker`, amount field). Check the other forms (`BillViews`, `BalanceViews`, `QuickExpenseViews`, `RecurringExpensesView`, `CategoriesView`, `BudgetViews`) only for leftover `brand` or flat backgrounds.

- [ ] **Step 1: `CategoryPicker`** shows every category in a 4-column grid of glass tiles, with no "More" tile. The selected one is filled with `category.color` and shows its symbol and name in white, or `onTile` if white fails 4.5:1. The rest show the symbol in its colour on glass. Keep the selected-state accessibility trait.
- [ ] **Step 2: Amount field:** large, centred and bold (`.money(.largeTitle, prominent: true)`), still bound through `Decimal(amountInput:)`. Save stays in the toolbar.
- [ ] **Step 3:** Run the unit tests and `ExpenseUITests`, `QuickExpenseUITests`, `BillUITests` and `CategoryUITests`. Expect them to pass. Screenshot the Add expense sheet in light and dark.
- [ ] **Step 4:** Suggest the commit message: `Restyle forms with a colour-filled category grid`.

### Task 6: Widgets, docs, full check, install

**Files:**
- Modify: `ios/ExpenseTrackerWidgets/ExpenseTrackerWidgets.swift`, `CLAUDE.md` (the "look is Ledger" bullet and any `Color.brand` mention), `.gitignore` (add `.superpowers/`)

- [ ] **Step 1: Widgets:** replace `containerBackground(Color.paper, for: .widget)` with the first two `pageGradient` stops as a `LinearGradient`, using ink text and `accent` / `positive` / `negative` from Task 1. Check the small, medium and lock screen families in light and dark.
- [ ] **Step 2: `CLAUDE.md`:** rewrite the look bullet to cover Sunrise + Market: gradient page, glass cards, the `accent` vs `positive` roles, that every list still needs `.ledgerPage()` and `.ledgerRows()`, that `CategoryColor` names are stored, and that `PaletteContrastTests` guards contrast.
- [ ] **Step 3:** Run the full suite in the background. Expect everything to pass; re-run any single failure on its own.
- [ ] **Step 4:** Install over the existing app on the owner's iPhone using the CLAUDE.md commands, without deleting the app first. Open it and check the balance matches what it showed before.
- [ ] **Step 5:** Suggest the commit message: `Match widgets and docs to the Sunrise + Market look`.
