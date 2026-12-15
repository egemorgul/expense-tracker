# Month-over-month category comparison

## Why

The user wants to see which categories grew or shrank compared with last month. Insights only charts total spending over time, and a category's page only lists its expenses.

## Goals

- On Insights, for a whole month: each category's spending this month next to last month's, sorted by the biggest change.
- A fair comparison mid-month: "this month so far" against last month up to the same day.
- On a category's page: a 6-month chart of that category, to tell a one-off from a trend.

## Non-goals

- Comparing custom date ranges. The section is hidden for them, like category budgets are now.
- Any change to stored data. This is views and pure calculation only, so there's no migration and no backup change.

## Anti-goals

- Arrows that mislead. A half-finished month must never be compared with a full one.

## Approaches

There is one sensible way. It uses the data Insights already has and Swift Charts, which `SpendingTrend` already uses. A separate "Compare" screen was considered and dropped, because it adds a step and the user looks at Insights anyway. Option B, comparing full months only, was rejected by the user because it never covers the current month.

## Design

- **The calculation (`CategoryComparison`, pure and unit-tested):** given the expenses, the selected month and today:
  - *Cutoff:* if the selected month is the current month, compare day 1 through today with day 1 through the same day of the previous month. If the previous month is shorter, its last day is used (on 31 March, all of February). Past months compare full month with full month. Future-dated expenses after today are left out of "so far".
  - Each row has the category name, `current`, `previous` (to the same day), `previousFullMonth`, and `change = current − previous`.
  - Rows are sorted by the absolute change, largest first. Categories with nothing in either month are left out. A category with nothing last month is marked "new".
- **Insights section "Compared with \<previous month name\>",** shown when `period.isWholeMonth()`, under the spending trend:
  - For each row, a bar in the category's color for this month, and a faded bar for last month to the same day, both on one shared scale.
  - On the right is the change: ▲ +48 € in the ink color when spending went up, ▼ −19 € in `Color.brand` when it went down, and "new" for a new category.
  - Under the rows, a small line for the current month only: "November up to the 15th · full month 1.240 €".
  - Tapping a row opens the category, as the rows below do now.
- **Category page:** a 6-month chart above the expense list, ending with the selected month. It reuses `SpendingTrend` with `monthlyTotals` of that category's expenses, shown only when a whole month is selected.
- **Tests:** unit tests for the cutoff (mid-month, the 31st into a shorter month, a past month), the sort order, "new", and categories left out. One UI test that adds expenses and sees the change on Insights.

## Left to the builder

- Exact bar heights and spacing within the Ledger palette.
- Accessibility labels for rows, for example "Food, 312 € this month, 264 € last month, up 48 €".
