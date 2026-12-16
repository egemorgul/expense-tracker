# Sunrise + Market: a vivid redesign of the iPhone app

Date: 2026-12-16
Status: draft, awaiting approval

## Intent

The app's "Ledger" look (paper, ink and one green) reads as dark and flat to its owner, especially in dark mode, where the page (#0E0E0D) and cards (#1A1A18) are nearly the same black and nothing has depth. The category colours already exist but only appear as small icons and thin bars.

The owner wants the app to feel **vivid**: colour with depth, used every day without getting tiring. They chose a mix of two drafted directions:

- **Sunrise:** soft gradient page, frosted (glass) cards, gentle shadows, a ring of spending in category colours.
- **Market:** a tile grid at the top of Home and bolder, saturated colour blocks.

Approved mockups (open in a browser): `.superpowers/brainstorm/45463-1797439644/content/mix-v1.html` (Home light and dark, Activity light) and `mix-v2.html` (Insights light and dark, Add expense sheet). `vivid-directions.html` holds the three original directions for reference.

## Goals

- Every screen, light and dark, gets a gradient page, frosted cards with depth, and visible colour.
- Category colours become the main source of colour: ring on Home, tinted icon tiles in lists, bars on Insights, filled tile when picked in the form.
- Home's top becomes a tile grid: balance + spending ring across the full width, then "Today" (budget) and "Next bill" tiles side by side.
- Dark mode gets a dusk gradient instead of near-black, with deeper, glowing versions of the same colours.
- Amounts stay as quick to read as today.

## Non-goals

- No change to data, models, storage, backups or migrations. This is visuals and layout only.
- No new features and no change to what each screen does or to navigation (three tabs: Home, Activity, Insights; the same sheets and toolbars).
- No new app icon. The Ledger icon stays; a matching icon can be a later task.

## Anti-goals (would count as failure even if it works)

- Noisy: colour everywhere so the numbers compete with decoration. Colour lives in the tiles, ring, category icons and charts; text and lists stay calm.
- Hard to read: text that fails contrast on gradients or glass.
- Losing behaviour: swipe-to-delete with Undo, the one primary "Add expense" button, forms that save straight away, or any UI test flow.

## Constraints (from the project)

- iOS 17 is the minimum. iOS 26's Liquid Glass (`glassEffect`) can be used only behind `#available(iOS 26, *)`, with a material-based fallback on earlier versions.
- `CategoryColor` raw values are stored. Change how each looks, never its name.
- Widgets use the shared palette in `Shared/Shared.swift` (`Color.paper`, `.ink`, `.brand`, `.negative`, `LedgerMark`) through `containerBackground(Color.paper, for: .widget)`. Any palette change reaches them.
- iOS 26 doesn't draw large navigation titles in this app, so every screen keeps an inline title. Big headings in the mockups (the Home date, "Activity", "Insights") are list content, the way Home's date already is.
- UI tests find things by text and accessibility identifiers. Keep labels and identifiers, or update the tests in the same change.
- Rows delete through `undoableDelete`, forms call `saveNow()`, and sheets open through `EditRequest`. The redesign must not route around these.

## Approaches considered

1. **Restyle in place (chosen).** Replace the palette and the shared modifiers (`ledgerPage`, `ledgerRows`, `ledgerSheet`, `ledgerCard`, `addExpenseButton`, `LedgerAppearance`) with the new style, keep every screen's `List`, and build the new pieces (Home tile grid, spending ring, category icon tiles) as cards inside lists with the existing `bareRow()`. This is the smallest change that reaches every screen. About 63 call sites already go through these modifiers. Swipe actions, Undo, and most UI tests keep working.
2. **Rebuild screens on `ScrollView`.** Closest to the mockups' freedom, but it throws away `List` behaviour (swipe actions on 4 screens, section layout, accessibility) and breaks most UI tests. Rejected: high cost for little visible gain.
3. **Hybrid: rebuild Home only, restyle the rest.** Gives Home full freedom, but leaves two ways of building screens. Rejected: the tile grid fits inside a `List` with `bareRow()`, so Home doesn't need it.

The owner handed over the how; this is the builder's pick.

## The design

### Palette (light / dark)

| Role | Light | Dark |
|---|---|---|
| Page gradient (top-left to bottom-right, ~168°) | #FFCFB4 → #FCD9EC → #D3E3FF → #D9F6EA | #3A1F3F → #241A45 → #14244A → #0F2F33 |
| Glass card fill | white at 66% | white at 8% |
| Glass card edge | white at 95%, 1 pt | white at 14%, 1 pt |
| Glass card shadow | soft violet (#50 3C 8C at ~50%), large blur, offset down | black at ~80%, large blur |
| Ink (main text) | #1B1F2A | #F3F1FA |
| Secondary text | ink at ~60% | ink at ~60% |
| Budget tile ("Today") | lilac #B9A2FF, dark ink text | violet #6B4FE0, light text |
| Bill tile ("Next bill") | orange #FF8A5C, dark ink text | orange #E2602F, light text |
| Accent (selected tab, highlights) | sunrise orange #FF6B3D | #FF8A5C |
| Money in (income, "after bills") | green #1E8A62 | mint #6FF0C0 |
| Money out over limit (`negative`) | keep current red | keep current red |
| Primary button | ink fill, white text | light ink fill, dark text |

Category colours keep their names. In dark mode each gets a brighter variant for bars and the ring, and a deep tint behind its icon (the mockups use e.g. Food #FF8A5C on #5A2E22, Travel #7FA2FF on #24346A).

### Shared pieces

- **Page:** the gradient behind every list, form and sheet, replacing flat `paper`.
- **Glass card:** list sections and standalone cards use the glass fill, edge and shadow, with corner radius 24 (26 on iOS 26 to match its lists). On iOS 26 use `glassEffect`; on iOS 17–25 use `.ultraThinMaterial` under the fill. With Reduce Transparency on, fall back to an opaque card.
- **Colour tile:** a solid-colour card (lilac or orange) with a soft shadow in its own colour. Used only on Home's two tiles and the selected category in the form.
- **Category icon:** the category's SF Symbol (not emoji) on a rounded square, 34 pt, tinted with a light wash of its colour (deep tint in dark mode).
- **Spending ring:** a ring split by category share of this period's spending, in category colours, with the total spent in the middle.
- **Bars and progress:** category colours on Insights; this period's bar in a sunrise gradient (orange to violet) with a soft glow in dark mode; a dashed line for the average.
- **Tab bar:** the system `TabView` bar, tinted with the accent. iOS 26 already draws it floating and frosted; on iOS 17–25 it stays the standard bar with a translucent background. No custom tab bar.
- **Accent vs green:** the orange accent takes over everything `Color.brand` does today *except* money: selected tab, tint (links, toolbar buttons, toggles, prompts like "Set a budget" and "Add bill"), selection and budget progress. Green is kept only for money coming in and positive amounts. Widgets follow the same split.
- **Add expense button:** stays the screen's one primary action, ink-filled with a soft shadow.

### Screens

- **Home:** date as a large heading (weekday small above). Then the tile grid: a full-width glass card with the main balance, "after bills" line and spending ring; below it the "Today" (budget) tile and the "Next bill" tile side by side. Then Apple Pay suggestions as glass cards with an ink "Record" button, quick adds as glass chips, other balances, upcoming bills, and Recent with category icons. Section order otherwise stays as today.
  - **Nothing on Home goes away.** The balance card keeps Add money, Move money and the History link (as small glass buttons under the amount). The "Today" tile takes over the budget section's content and tapping it opens the budget form, as the budget section does today. The "Next bill" tile is a summary; tapping it scrolls to (or opens) that bill, and the full Upcoming list stays below. "Spent this month" moves into the ring's centre.
  - **The ring covers the calendar month**, the same total as Home's current "Spent this month" and Activity's summary. (The mockup's €240 is a placeholder; it should match.)
- **Activity:** large "Activity" heading, the All / Spent / Income filter as a glass segmented control with an ink selected segment, glass search field, a two-card summary (spent this month, income in green), then day groups as glass cards with category icons.
- **Insights:** large heading, period choice as a glass control, a glass card with the period total and six-month bars, then "By category" rows: icon, name, amount, a coloured share bar and a small up/down tag against last month (orange-tinted up, green-tinted down).
- **Add expense (and the other forms):** sheet on a soft light gradient (dusk in dark mode). The amount is large and centred with the available balance under it. Categories are a 4-column grid of glass tiles showing every category, as today (no "More" tile hiding some); the chosen one fills with its colour. Pay from, Date, Note and Repeat monthly share one glass card. Save stays in the toolbar on every form, as today; the mockup's full-width "Save expense" button is left out so each form keeps one Save and the UI tests that tap it keep working.
- **Other screens** (Bills, Recurring, Categories, Balance history, Backup, budget and balance forms): same page, glass sections and category icons, no new layouts.
- **Widgets:** same gradient as the page (or its first two colours, if a full gradient looks busy at widget size), ink text, accent and money colours from the new palette.

### Decided by the owner

- The direction: Sunrise's gradient and glass with Market's tile grid and bolder colour.
- Light and dark versions of the same design, with dark as a dusk gradient.
- The mockups above as the look to match.

## Left to the builder

- Exact shades where contrast needs it. All text must meet WCAG AA (4.5:1 for body text, 3:1 for large bold amounts). The mockups' small white text on the dark-mode orange tile is likely too low; darken the tile or use dark text.
- Exact dark-mode variants of the 12 category colours.
- Spacing, shadow values and how the Home grid's tiles size with Dynamic Type (they can stack into one column at the largest sizes).
- Whether `LedgerAppearance`, `ledgerPage` and similar keep their names or get new ones, and updating `CLAUDE.md`'s "The look is Ledger" rule to describe the new style.
- How the Next bill tile behaves with no bills (e.g. show the next recurring expense, or a calm empty state) and the Today tile with no budget set (e.g. a "Set a budget" prompt).
- Snapshot or UI test updates needed where labels move.

## Proof

- Unit and UI test suites pass.
- Screenshots of Home, Activity, Insights and Add expense in the simulator, light and dark, checked against the mockups.
- Contrast checked for text on the gradients, glass and tiles.
- Installed over the existing app on the owner's iPhone, data intact.
