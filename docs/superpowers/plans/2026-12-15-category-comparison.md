# Category Comparison Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show which categories grew or shrank compared with last month on Insights, and a 6-month chart on each category's page.

**Architecture:** A pure `CategoryComparison` calculation works out the rows for a selected month at a given date. Insights shows them in a new section. The category page reuses Insights' `SpendingTrend` chart, which becomes internal, with the category's `monthlyTotals`.

**Tech Stack:** Swift, SwiftUI, Swift Charts, XCTest, iOS 17+, with the XcodeGen project in `ios/`.

**Spec:** `docs/superpowers/specs/2026-12-15-category-comparison-design.md`

## Global Constraints

- No stored-data changes: no `@Model`, `Backup` or migration edits.
- Both new views only show when `period.isWholeMonth()`.
- Colors: ▼ (spent less) in `Color.brand`, ▲ (spent more) in `Color.ink`, last month's bar faded (`Color.chartMuted`), and supporting text in `Color.inkSecondary`. Sections use `.ledgerRows()`.
- The user commits. Don't run `git commit` unless they ask.
- Unit tests use `-only-testing:ExpenseTrackerTests`, with the same command as CLAUDE.md.

## Review Focus

1. **Today is the 31st and last month had 30 days.** All of last month is compared. Pinned in Task 1.
2. **An expense dated later this month** is left out of "so far" on the current month, but counted when a past month is selected. Pinned in Task 1.
3. **The selected month is after today:** the comparison is full month against full month, and stays empty unless future-dated expenses exist. Pinned in Task 1.
4. **A category spent last month but not this month** shows up with ▼ and a current total of 0, and is not marked new. Pinned in Task 1.
5. **January:** the previous month is December of the year before. Pinned in Task 1.

---

### Task 1: `CategoryComparison`

**Files:**
- Create: `ios/ExpenseTracker/CategoryComparison.swift`
- Test: `ios/ExpenseTrackerTests/CategoryComparisonTests.swift`

**Interfaces:**
- Produces:
  - `struct CategoryChange: Identifiable, Equatable { let categoryName: String; let current: Decimal; let previous: Decimal; var change: Decimal { current - previous }; var isNew: Bool { previous == 0 && current > 0 }; var id: String }`
  - `struct CategoryComparison: Equatable { let previousMonth: Date /* first moment */; let lastComparedDay: Int? /* nil when whole months are compared */; let previousFullTotal: Decimal; let rows: [CategoryChange] }`
  - `init(expenses: [Expense], month: Period, at date: Date, calendar: Calendar = .current)`
- Rule: when `date` falls inside `month`, the current range is from the start of the month to the end of `date`'s day. The previous range is from the start of the previous month to the same day number, capped at that month's last day. Otherwise both are whole months. Rows leave out categories with 0 in both, and are sorted by `abs(change)` descending, then by name.

- [ ] **Step 1: Write the failing tests.** Use a calendar fixed to GMT, and dates built with `DateComponents`.
  - `testMidMonthComparesWithLastMonthUpToTheSameDay`: on 15 Dec, Food is 10 on 3 Dec, and in Nov it's 20 on 10 Nov and 50 on 20 Nov. Expect rows `[Food current 10, previous 20]`, `lastComparedDay == 15`, and `previousFullTotal == 70`.
  - `testThirtyFirstComparesWithAllOfAShorterMonth`: on 31 Dec, with Nov 30 at 5, the previous total includes it, and `lastComparedDay == 31`.
  - `testLaterDatedExpensesWaitUntilTheirDay`: on 15 Dec, an expense on 20 Dec is left out.
  - `testPastMonthComparesWholeMonths`: select November on 15 Dec. Expect whole Nov against whole Oct, and `lastComparedDay == nil`.
  - `testJanuaryComparesWithDecemberOfTheYearBefore`.
  - `testRowsAreSortedByBiggestChangeAndUnusedCategoriesLeftOut`: Food +5, Transport −30 and Other 0/0 give `["Transport", "Food"]`.
  - `testCategoryOnlyThisMonthIsNewAndOnlyLastMonthIsNot`.
- [ ] **Step 2: Run them to make sure they fail.** Expected: a compile error.
- [ ] **Step 3: Implement the calculation.**
- [ ] **Step 4: Run `-only-testing:ExpenseTrackerTests/CategoryComparisonTests`.** Expected: all pass.

### Task 2: Insights section

**Files:** Modify `ios/ExpenseTracker/InsightsView.swift`

**Interfaces:**
- Consumes: `CategoryComparison`.
- Produces: `private struct CategoryComparisonSection: View`, with `comparison`, `categoriesByName`, `total scale = max over rows of max(current, previous)`, and a header reading "Compared with \(previousMonth, .month(.wide))". Each row is a `NavigationLink(value: categoryName)` holding the name, two bars (category color, and `Color.chartMuted` for last month) and a change label: "▲ +48 €", "▼ −19 €" or "new". The accessibility label is "\(name), \(current) this month, \(previous) last month, up/down \(abs change)", with "same" when the change is 0. The footer, when `lastComparedDay != nil`, reads "\(previous month) up to the \(day ordinal) · full month \(previousFullTotal)".
- InsightsView shows it after `SpendingTrend` when `showsBudgets` (a whole month) is true and `rows` isn't empty. It needs today's date: add `let today: Date` to `InsightsView`, passed from ContentView's `now` (which already moves on at midnight).

- [ ] **Step 1: Build it.** Then run `xcodegen generate` and the unit tests. Expected: they pass.

### Task 3: The category page's 6-month chart

**Files:** Modify `ios/ExpenseTracker/InsightsView.swift` (make `SpendingTrend` internal) and `ios/ExpenseTracker/CategoryHistoryView.swift`

- [ ] **Step 1:** When `period.isWholeMonth()` and the category has expenses in any of the 6 months, add a section `SpendingTrend(months: categoryExpensesAllTime.monthlyTotals(endingWith: period.from, count: 6))` under the total card.
- [ ] **Step 2: Build and run the unit tests.** Expected: they pass.

### Task 4: UI test, suite and review

**Files:** Create `ios/ExpenseTrackerUITests/InsightsUITests.swift` (`final class InsightsUITests: UITestCase`)

- [ ] **Step 1: Write `testComparisonShowsWhatGrewSinceLastMonth`.** Add a 12.50 expense today. On Insights, expect the "Compared with \<last month\>" text, and a row whose label contains "up \(euros("12.5"))" and is marked new. Tap it, and expect the category page to show "Last 6 months".
- [ ] **Step 2: Run it alone.** Expected: PASS.
- [ ] **Step 3: Run the full suite in the background,** then rerun any failure on its own.
- [ ] **Step 4: Get a fresh reviewer for the whole change.**
