# Apple Pay suggestions — design

## Why

The user pays almost everything with Apple Pay on their iPhone and keeps forgetting to log some of it. A reconciliation against UniCredit on Dec 16 found the app 37,35 € off, mostly from payments that never made it into the app. iOS doesn't let an app read bank notifications. The Shortcuts **Transaction** automation, which runs each time a Wallet card is used, is the supported way in.

## What the user sees

- **One-time setup:** in Shortcuts → Automation, the user creates a **Transaction** automation for their UniCredit card, set to **Run Immediately**. Its only step is the app's **Suggest Expense** action, with Amount and Merchant passed in. The app can't create that automation itself.
- **When they pay:** nothing visible. The action stores the suggestion silently without opening the app.
- **When they open the app:** Home shows a **From Apple Pay** section above Quick adds, oldest first:

  ```
  FROM APPLE PAY
  Carrefour 0613            25,21 €
  Today 14:02 · Grocery     [Record] [✕]
  ```

- **Record, shop seen before:** one tap saves an ordinary expense with the payment's amount, its time and the remembered category, from the main account, with the shop as the note. Undo appears as it does for quick adds.
- **Record, new shop:** a category list opens first. The choice is saved, then remembered for that shop.
- **Tap the row:** Add expense opens prefilled, so the user can change the amount to their own share when paying for friends. Saving there also remembers the category and removes the suggestion.
- **✕ (Dismiss):** removes the suggestion, for example a payment already logged by hand.

## Rules

- Suggestions aren't real data until recorded, so they live in the App Group's UserDefaults (`group.com.egemorgul.ExpenseTracker`), not SwiftData. That means no migration and no backup entry. Losing them just means losing unrecorded hints.
- The shop → category memory also lives in UserDefaults. It's keyed by the merchant name, trimmed and case-insensitive. If it's lost, the user picks the category again.
- A remembered category that has since been deleted counts as unknown, so the category list opens.
- Each suggestion stores the amount, the merchant, the time the action ran, and an id.
- Amounts arrive as a currency amount from Shortcuts. Non-euro payments still appear but always open the form (no one tap), since their euro amount isn't known.
- Missing or empty merchant → "Apple Pay". Zero or negative amounts (refunds) are ignored.
- No duplicate detection against expenses the user logged by hand. Dismiss covers it.
- Under `-uiTesting`, the action writes to a separate defaults suite, so tests can't touch the real queue.

## Approaches considered

- **Shortcuts Transaction automation plus an App Intent (chosen):** the only supported way on iOS 17+ to react to Apple Pay.
- **Reading bank notifications:** iOS doesn't allow it.
- **Bank account APIs (open banking):** these need a paid aggregator, a server and the user's bank login. Too much for a personal app.

For the Record behaviour, the user chose one tap (category remembered per shop) over always opening the form.

## Left to the builder

- The action's exact parameter types (`IntentCurrencyAmount` for the amount, `String` for the merchant).
- How the merchant arrives (for example "Carrefour 0613" or "CARREFOUR"), checked on the phone after install, since the simulator can't run Apple Pay.
- Section styling follows Ledger (`.ledgerRows()`, `Color.inkSecondary` for the time and category line).
