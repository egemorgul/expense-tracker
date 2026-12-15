# Income Budget Top-up Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Income marked "Also add to budget" raises the budget for the period it's dated in, in the app and in the widget.

**Architecture:** A stored flag on `BalanceEntry` is the single source. The shared budget maths in `Shared/BudgetPlan.swift` takes `topUps: [BudgetSpending]` next to spending and bills. `BudgetSnapshot` carries them to the widget. The form gains a toggle, and the budget card gains a line.

**Tech Stack:** Swift, SwiftUI, SwiftData, WidgetKit, XCTest, iOS 17+, with the XcodeGen project in `ios/`.

**Spec:** `docs/superpowers/specs/2026-12-15-income-budget-top-up-design.md`

## Global Constraints

- Before the field is added, `StoreMigrationTests` gets a snapshot of the current schema (V9, which includes `QuickExpense`). The new field is `var addsToBudget: Bool = false`.
- `Backup.currentVersion` goes from 4 to 5. `BalanceEntryRecord.addsToBudget` is decoded as false when missing.
- `BudgetSnapshot.topUps` is decoded with `decodeIfPresent ?? []`.
- A top-up only counts when `addsToBudget && countsAsIncome`, so never for transfers or starting balances.
- The user commits.

## Review Focus

1. **Turning on Starting balance** turns the top-up off, and a saved starting balance never counts even if the flag is stored. Task 3 pins it through `countsAsIncome`.
2. **Income dated in an earlier budget period** raises only that period. Task 3 pins it.
3. **Editing income to turn the toggle off** lowers the budget again. The calculation reads the flag live; the UI test pins it.
4. **Deleting the income and undoing** brings the top-up back. The flag goes through `BalanceEntryRecord`, which Task 2 pins.
5. **An old widget copy without `topUps`** still loads. Task 3 pins it.

---

### Task 1: Stored field and migration
**Files:** `ios/ExpenseTracker/Balance.swift`, `ios/ExpenseTrackerTests/StoreMigrationTests.swift`
- [ ] Add `StoreV9`, copying V8 plus `QuickExpense`, documented as "before income could top up the budget". Add the tests `testExistingIncomeDoesNotTopUpTheBudget` (old entries read false) and `testBudgetTopUpSurvivesARelaunch`. Run them and see them fail.
- [ ] Add `var addsToBudget: Bool = false` with an `init` parameter `addsToBudget: Bool = false`. Run the tests: they pass.

### Task 2: Backup
**Files:** `ios/ExpenseTracker/Backup.swift`, `ios/ExpenseTrackerTests/BackupTests.swift`
- [ ] Tests: the round trip keeps `addsToBudget: true`, a version 4 entry without the key restores as false, and the version is 5. Run them and see them fail.
- [ ] Add `let addsToBudget: Bool?` to `BalanceEntryRecord`. Write `true` or `nil` so older files and diffs stay small, and have `makeEntry` set `addsToBudget ?? false`. Set `currentVersion = 5`. Run the tests: they pass.

### Task 3: Budget maths and widget copy
**Files:** `ios/Shared/BudgetPlan.swift`, `ios/ExpenseTracker/Budget.swift`, `ios/ExpenseTracker/ContentView.swift`, `ios/ExpenseTrackerTests/BudgetTests.swift`
- **Interfaces:**
  - `BudgetPlan.status(spending:bills:topUps: [BudgetSpending] = [], at:calendar:)`.
  - `BudgetDay.init(... topUps: [BudgetSpending] = [] ...)`. Its `amount` is the plan amount plus the top-ups in the period, and `let topUps: Decimal`.
  - `BudgetSnapshot.topUps: [BudgetSpending] = []`.
  - `BudgetSnapshot.init(plan:expenses:bills:entries: [BalanceEntry] = [], at:)` keeps the qualifying entries dated from the period start on, and none when there's no plan.
  - `[BalanceEntry].budgetTopUps`.
- [ ] Tests:
  - `testIncomeToppingUpRaisesThisPeriodsBudget`: a plan of 1000, a 50 top-up on 10 Sep, on 10 Sep. Expect `amount == 1050`, `topUps == 50`, and a daily budget of `1050/21`, rounded down.
  - `testTopUpOutsideThePeriodIsIgnored`.
  - `testWidgetCopyHoldsOnlyIncomeMarkedForTheBudget`: a transfer, a starting balance with the flag, unflagged income and flagged income. Only the last one is kept.
  - `testWidgetCopySavedBeforeTopUpsStillLoads`.
  - The round trip includes top-ups.
- [ ] Run them and see them fail. Implement. Pass `entries: balanceEntries` in ContentView. Run the tests: they pass.

### Task 4: Toggle and card line
**Files:** `ios/ExpenseTracker/BalanceViews.swift`, `ios/ExpenseTracker/BudgetViews.swift`, `ios/ExpenseTracker/HomeView.swift` (pass whether a budget exists)
- [ ] `BalanceEntryView` gains `@State addsToBudget` and a `hasBudget: Bool` parameter (default false), passed from Home and Activity. The toggle "Also add to budget" is shown when it's not a transfer, not a starting balance, and `hasBudget`. Its footer reads "Raises the budget for the period this is dated in". `onChange(isStartingBalance)` turns it off. Save writes `addsToBudget && !isStartingBalance`.
- [ ] `ActiveBudget` shows "Includes \(day.topUps.euros) added from income" in `Color.inkSecondary` when `topUps > 0`.
- [ ] Build and run the unit tests.

### Task 5: UI test, suite, review
**Files:** `ios/ExpenseTrackerUITests/BudgetUITests.swift`
- [ ] `testIncomeCanTopUpTheBudget`: set a budget (follow the existing budget test's steps). Add money 50 with "Also add to budget" on. Expect "Includes \(euros("50")) added from income". Delete the income from Balance history and expect the line to be gone.
- [ ] Run it alone, then the full suite in the background, then a fresh review.
