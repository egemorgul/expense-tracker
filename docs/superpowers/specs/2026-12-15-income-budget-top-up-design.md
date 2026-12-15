# Income that tops up the budget

## Why

When extra money comes in mid-month, like €50 from a side job, the user wants to spend it that month. Today income only raises account balances, so the budget and the daily figure don't change.

## Goals

- When adding income, a toggle "Also add to budget" raises the budget by the whole amount, for the budget period the income is dated in.
- Deleting or undoing that income takes the top-up away with it. Editing the income can turn the toggle on or off.
- The app and the budget widget show the same daily budget.
- The budget card shows that top-ups raised it.

## Non-goals

- Adding only part of an amount (option B). It can come later by turning the stored yes/no into an amount, with a migration.
- Top-ups from transfers or starting balances.

## Anti-goals

- Losing or changing existing data. The phone holds the only copy.
- The widget and the app disagreeing about the daily budget.

## Approaches

- **Mark the income entry (chosen).** A new stored field, `BalanceEntry.addsToBudget: Bool = false`, on the income itself. Delete, Undo, backup and restore all carry it with the entry, so there's nothing to keep in sync.
- A separate top-up model linked to the entry. Rejected, because it adds a second record that has to be kept in sync with the income through edits, deletes and undo.
- Raising `Budget.amount` directly. Rejected, because it's permanent: it would carry into every later month, and deleting the income wouldn't undo it.

## Design

- **Data:** `BalanceEntry.addsToBudget: Bool = false`. The default lets existing stores migrate with every entry off.
  - Before the change, `StoreMigrationTests` gets a snapshot of the current schema (V9), plus tests that old data is kept with the field false and that a true value survives a relaunch.
  - `Backup.BalanceEntryRecord` gets an optional `addsToBudget` field, read as false when it's missing. `currentVersion` goes to 5, files from versions 1 to 4 still restore, and `BackupTests` gets a round trip.
- **Calculation (`Shared/BudgetPlan.swift`, used by the app and the widget):** `BudgetPlan.status` and `BudgetDay` take `topUps: [BudgetSpending]`, each a date and an amount. The day's `amount` is the plan amount plus the top-ups dated within the period. `BudgetDay` also exposes `topUps: Decimal` for the card.
- **Widget copy:** `BudgetSnapshot` gains `topUps`, built from entries where `addsToBudget && countsAsIncome`. It's decoded with a default of empty, so a copy saved before the change still loads. The app republishes it whenever entries change.
- **Add money form (`BalanceEntryView`):** an "Also add to budget" toggle, off by default. It's shown only for income, so not for transfers or when "Starting balance" is on, and only when a budget exists. Its footer reads "Raises the budget for the period this is dated in". Turning on "Starting balance" turns the top-up off.
- **Budget card on Home:** when top-ups apply, a line under the total: "Includes 50 € added from income".
- **Tests:**
  - Unit: the plan amount plus top-ups inside the period, top-ups outside the period ignored, and a daily budget that rises the same day. The snapshot round trip, and decoding an old snapshot without `topUps`. Migration and backup as above.
  - UI: set a budget, add income with the toggle on, see the daily budget rise and the "Includes" line, then delete the income and see both go back.

## Left to the builder

- Exact copy and placement of the "Includes" line within the budget card's style.
- Whether the Balance history row shows a small marker for top-up income. Optional, not required.
