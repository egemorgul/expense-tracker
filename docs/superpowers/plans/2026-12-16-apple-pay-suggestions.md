# Apple Pay Suggestions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Shortcuts action, "Suggest Expense", queues each Apple Pay payment, and Home offers to record it, in one tap for a shop it already knows.

**Architecture:**
- **Storage:** a small `PaymentSuggestionStore` keeps the queue and the shop → category memory in the App Group's UserDefaults. SwiftData isn't touched, so there's no migration or backup change.
- **The action:** an App Intent (`SuggestExpenseIntent`) appends a suggestion through the store.
- **Recording:** `UndoableDelete.record(_:categoryName:store:)` turns a suggestion into an ordinary `Expense`, with Undo.
- **Home:** a "From Apple Pay" section, a category dialog for new shops, and a prefilled `ExpenseFormView` when the row is tapped.

**Tech Stack:** Swift, SwiftUI, SwiftData, AppIntents, XCTest, iOS 17+. XcodeGen: run `xcodegen generate` from `ios/` after adding files.

**Spec:** `docs/superpowers/specs/2026-12-16-apple-pay-suggestions-design.md`

## Global Constraints

- **Storage location:** suggestions and shop memory live in `UserDefaults(suiteName: "group.com.egemorgul.ExpenseTracker")`, under the keys `paymentSuggestions` and `merchantCategories`.
- **UI tests:** under `-uiTesting`, the store uses the suite `ExpenseTracker.uiTesting.suggestions`, cleared at launch. The real queue is never read or written.
- **Shop names:** an empty merchant becomes "Apple Pay". Memory keys are the merchant trimmed and lowercased.
- **Ignored payments:** amounts ≤ 0 are dropped.
- **Non-euro payments:** only `currencyCode == "EUR"` gets one-tap Record. Any other currency always opens the form.
- **Recorded expense:** account `.main`, note = merchant, date = the suggestion's date (when the payment happened).
- **Ledger styling:** `.ledgerRows()` on the section and `Color.inkSecondary` for the second line.
- **Commits:** ask the user before committing, as for the other features.
- **Unit tests:** `xcodebuild test -project ExpenseTracker.xcodeproj -scheme ExpenseTracker -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath build/DerivedData -only-testing:ExpenseTrackerTests`, with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

## Review Focus

1. **A remembered category that was deleted since** must not one-tap into a missing category. The category dialog opens instead. Task 4's UI test deletes nothing, so `PaymentSuggestionStore.categoryForOneTap` is unit-tested in Task 3.
2. **Undo after Record** brings the suggestion back as well as removing the expense, so the payment isn't lost. Task 3 tests this.
3. **Two payments at the same shop** both show, oldest first, and recording one leaves the other. Task 1 tests the order, Task 3 the removal by id.
4. **A failed save on Record** keeps the suggestion queued and throws. Task 3 checks that the suggestion is only removed after `saveNow()` succeeds.
5. **Payments made while the app is open in the background** appear when it comes back to the foreground. Home reloads on `scenePhase == .active` (Task 4). This can only be checked on the phone.

---

### Task 1: PaymentSuggestionStore

**Files:**
- Create: `ios/ExpenseTracker/PaymentSuggestion.swift`
- Test: `ios/ExpenseTrackerTests/PaymentSuggestionStoreTests.swift`

**Interfaces:**
- Produces:
  - `struct PaymentSuggestion: Codable, Identifiable, Equatable { let id: UUID; let amount: Decimal; let currencyCode: String; let merchant: String; let date: Date; var isEuro: Bool }`
  - `struct PaymentSuggestionStore`, with:
    - `init(defaults: UserDefaults)`
    - `static var live: PaymentSuggestionStore`, which uses the App Group suite, or the uiTesting suite under `-uiTesting`
    - `var pending: [PaymentSuggestion]`, sorted by date ascending
    - `@discardableResult func add(amount: Decimal, currencyCode: String, merchant: String?, at: Date) -> PaymentSuggestion?`, which returns nil when the amount is ≤ 0
    - `func remove(id: UUID)`
    - `func insert(_ s: PaymentSuggestion)`, used by Undo
    - `func rememberedCategory(for merchant: String) -> String?`
    - `func remember(categoryName: String, for merchant: String)`

- [ ] **Step 1: Write failing tests.** Each test uses a fresh `UserDefaults(suiteName: UUID().uuidString)!`:
  - `testAddQueuesTheSuggestion`: amount 25.21, "EUR", "Carrefour 0613" → `pending.count == 1`, merchant, amount and isEuro all match.
  - `testRefundsAndZeroAreIgnored`: add −5 and 0 → `pending.isEmpty`, and `add` returned nil.
  - `testEmptyMerchantBecomesApplePay`: merchant `nil` and `"  "` → both give `"Apple Pay"`.
  - `testPendingIsOldestFirst`: add at t+60, then at t → `pending.map(\.date) == [t, t+60]`.
  - `testRemoveTakesOnlyThatSuggestion`: two at the same shop, remove the first's id → only the second is left.
  - `testQueueSurvivesANewStore`: add, then make a new store on the same defaults → it's still pending.
  - `testRememberedCategoryIgnoresCaseAndSpaces`: remember "Grocery" for "Carrefour 0613" → `rememberedCategory(for: " CARREFOUR 0613 ") == "Grocery"`, and an unknown shop gives nil.
  - `testNonEuroIsNotEuro`: "USD" → `isEuro == false`.
- [ ] **Step 2: Run the tests.** Expected: they fail to compile, because `PaymentSuggestionStore` doesn't exist yet.
- [ ] **Step 3: Implement it.** The queue is JSON-encoded `[PaymentSuggestion]` under `paymentSuggestions`. The memory is `[String: String]` under `merchantCategories`. When `-uiTesting` is set, `live` calls `removePersistentDomain(forName:)` once per launch, guarded by a static flag.
- [ ] **Step 4: Run the unit tests.** Expected: all pass.

### Task 2: Suggest Expense action

**Files:**
- Create: `ios/ExpenseTracker/SuggestExpenseIntent.swift`
- Modify: `ios/ExpenseTracker/ExpenseTrackerApp.swift` (UI-test seeding only)
- Test: `ios/ExpenseTrackerTests/PaymentSuggestionStoreTests.swift`

**Interfaces:**
- Consumes: `PaymentSuggestionStore.add`.
- Produces:
  - `struct SuggestExpenseIntent: AppIntent`, with title "Suggest Expense" and `openAppWhenRun = false`
  - `@Parameter(title: "Amount") var amount: IntentCurrencyAmount`
  - `@Parameter(title: "Merchant") var merchant: String?`
  - `static func suggest(amount: IntentCurrencyAmount, merchant: String?, in store: PaymentSuggestionStore, at: Date) `, which `perform()` calls with `.live` and `.now`, then returns `.result()`

- [ ] **Step 1: Write a failing test.** `testIntentQueuesASuggestion`: `SuggestExpenseIntent.suggest(amount: IntentCurrencyAmount(amount: 3.2, currencyCode: "EUR"), merchant: "Café Nero", in: store, at: t)` → one pending suggestion, 3.2, "Café Nero".
- [ ] **Step 2: Run it.** Expected: compile failure.
- [ ] **Step 3: Implement the intent.** Also, in the app's init under `-uiTesting`, read each launch argument after `-seedPaymentSuggestion` in the form `merchant|amount|currency`, parse the amount with `Decimal(amountInput:)`, and add it to `.live`, dated now minus its index in minutes so the order is stable.
- [ ] **Step 4: Run the unit tests.** Expected: pass. Then build for the simulator. Expected: BUILD SUCCEEDED, which confirms the AppIntents metadata processor accepted the intent.

### Task 3: Record a suggestion with Undo

**Files:**
- Modify: `ios/ExpenseTracker/UndoableDelete.swift`, `ios/ExpenseTracker/PaymentSuggestion.swift`
- Test: `ios/ExpenseTrackerTests/UndoableDeleteTests.swift`, `ios/ExpenseTrackerTests/PaymentSuggestionStoreTests.swift`

**Interfaces:**
- Produces:
  - `func record(_ suggestion: PaymentSuggestion, categoryName: String, store: PaymentSuggestionStore, in context: ModelContext) throws` in `UndoableDelete`. It inserts the Expense, `saveNow()`s, and on success removes the suggestion, remembers the category, and offers "\(merchant) \(amount.euros) added". Undo deletes the expense and re-inserts the suggestion.
  - `extension PaymentSuggestionStore { func categoryForOneTap(_ s: PaymentSuggestion, existing: [String]) -> String? }`. It returns nil when the suggestion isn't in euros, the shop is unknown, or its remembered category isn't in `existing`.

- [ ] **Step 1: Write failing tests**, in the in-memory container style of the existing UndoableDeleteTests:
  - `testRecordingASuggestionAddsAnExpense`: the expense has amount 25.21, categoryName "Grocery", note "Carrefour 0613", the suggestion's date, and account main. The suggestion is no longer pending, and `rememberedCategory == "Grocery"`.
  - `testUndoingARecordedSuggestionBringsItBack`: run the captured offer's undo → no expenses, and the suggestion is pending again with the same id.
  - `testOneTapNeedsAKnownExistingCategory` (store tests): unknown shop → nil; remembered "Grocery" with existing ["Grocery"] → "Grocery"; existing [] → nil; USD with a remembered shop → nil.
- [ ] **Step 2: Run them.** Expected: compile failure.
- [ ] **Step 3: Implement both members.**
- [ ] **Step 4: Run the unit tests.** Expected: all pass.

### Task 4: Home section, category dialog and prefilled form

**Files:**
- Create: `ios/ExpenseTracker/PaymentSuggestionViews.swift`
- Modify: `ios/ExpenseTracker/HomeView.swift`, `ios/ExpenseTracker/ExpenseFormView.swift`
- Test: `ios/ExpenseTrackerUITests/PaymentSuggestionUITests.swift`

**Interfaces:**
- Consumes: everything above.
- Produces:
  - `PaymentSuggestionsSection(suggestions:, record: (PaymentSuggestion) -> Void, open: (PaymentSuggestion) -> Void, dismiss: (PaymentSuggestion) -> Void)`
    - Header: "From Apple Pay".
    - Each row shows the merchant and the amount (in euros, or "\(amount) \(currencyCode)" otherwise) on the first line, and the date with the remembered category in `Color.inkSecondary` on the second.
    - Buttons: "Record" (label "Record \(merchant)") and a "✕" button labelled "Dismiss \(merchant)".
    - The section is hidden when there are no suggestions.
  - `ExpenseFormView.init(balances: Balances, suggestion: PaymentSuggestion, onSaved: @escaping (String) -> Void)`. It prefills the amount, the note = merchant and the date, and calls `onSaved(categoryName)` after a successful save.
  - `HomeSheet.recordSuggestion(PaymentSuggestion)`, with id = the suggestion's uuid string.

- [ ] **Step 1: Write the failing UI test** `PaymentSuggestionUITests`. Launch with `-seedPaymentSuggestion "Carrefour 0613|25,21|EUR" "Carrefour 0613|3,58|EUR" "Shop USA|10|USD"`. Then check:
  1. Tap "Record Carrefour 0613" (the first) → a dialog "Category for Carrefour 0613" → tap "Grocery" → "Carrefour 0613 25,21 € added" appears.
  2. Tap "Record Carrefour 0613" again → recorded at once with no dialog, and "3,58 €" is in Recent.
  3. Tap "Record Shop USA" → the Add expense form opens with the amount field "10".
  4. Cancel, then tap "Dismiss Shop USA" → the section is gone.
- [ ] **Step 2: Run it.** Expected: it fails, because no "Record" button exists.
- [ ] **Step 3: Implement it.**
  - HomeView holds `@State suggestions = PaymentSuggestionStore.live.pending`, reloaded on `.onChange(of: scenePhase)` to `.active` and after each action.
  - The section goes above `QuickExpensesSection`.
  - Record: if `categoryForOneTap` gives a category, call `undoableDelete.record` directly. Otherwise show `.confirmationDialog("Category for \(merchant)")` with one button per category name.
  - Row tap → `.recordSuggestion`.
  - The form's `onSaved` removes the suggestion and remembers the category.
  - A failed save shows the existing `saveError` errorAlert.
- [ ] **Step 4: Run the new UI test and the unit tests.** Expected: pass.
- [ ] **Step 5: Run the full UI suite in the background.** Expected: green, apart from the known flaky tests, which must pass when rerun alone.
- [ ] **Step 6: Update the docs.** Add a CLAUDE.md bullet: "Apple Pay suggestions aren't data until recorded: `PaymentSuggestionStore` keeps them and the shop→category memory in App Group UserDefaults; `SuggestExpenseIntent` is run by the user's Shortcuts Transaction automation." Suggest the commit message "Suggest expenses from Apple Pay payments".
