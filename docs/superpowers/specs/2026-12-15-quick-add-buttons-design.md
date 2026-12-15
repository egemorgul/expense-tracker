# Quick-add buttons on Home

## Why

Some expenses repeat often at a fixed price, like a Lime ride at €1.80 or a morning pack of cigarettes. Filling in the Add expense form each time is slow, so the user wants one tap that records it for today.

## Goals

- The user can make their own buttons, each with a name, an amount, a category and an account.
- One tap on Home adds an ordinary expense, dated now, with the button's name as its note.
- An accidental tap can be undone.

## Non-goals (for now)

- Widget buttons. The widget only reads a copy of the balances and can't write the store, and the user's widget slots are full. Revisit if asked.
- Siri, Shortcuts and the Action button.
- Per-button stats in Insights.

## Anti-goals

- The tap must never silently fail to save, or save twice.
- Editing or deleting a button must never change expenses it already added.

## Approaches

- **A. A row of buttons on Home.** One tap, with Undo. **Chosen by the user:** it is the fastest option after a ride.
- B. Buttons at the top of the Add expense form, which fill in the form. Harder to tap by accident, but takes three taps.
- C. A long-press menu on the Add expense button. Home doesn't change, but nobody would find it, and it takes two steps.

## Design

- **New model `QuickExpense`:** `name`, `amount`, `categoryName`, `accountName` and `order`. Like `RecurringExpense`, it only creates ordinary `Expense`s.
- **Data safety (from CLAUDE.md):** add the current schema to `StoreMigrationTests` before adding the model. Add `QuickExpenseRecord` to `Backup` as an optional field, with a restore step and a `BackupTests` round trip, and bump `currentVersion` to 4. Version 3 files must keep restoring.
- **Home:** a horizontally scrolling row of chips just under the main balance card, ending in a **+** chip. Each chip shows the category icon, the name and the amount. When the user has no buttons yet, only "+ Quick add" shows.
- **Tap:** inserts the expense and calls `saveNow()`, then shows "Lime €1.80 added · Undo" through the existing undo banner. Undo deletes that expense. If the save fails, the change is rolled back and an `errorAlert` is shown.
- **Make and edit:** a small sheet (`.ledgerSheet()`) with name, amount (`Decimal(amountInput:)`), a category picker and an account picker. Long-pressing a chip offers Edit and Delete. Delete gets the same Undo.
- **Categories:** my call is to block deleting a category that a button uses, matching the existing rule for categories with expenses.
- **Tests:** unit tests for the tap (it adds one expense with the right fields, and Undo removes it), the migration and the backup round trip. One UI test in a new `QuickExpenseUITests` that makes a button, taps it and checks the expense appears.

## Left to the builder

- Order of the chips: creation order for now, so `order` is set but there's no reordering UI yet.
- Exact chip styling within the Ledger palette.
