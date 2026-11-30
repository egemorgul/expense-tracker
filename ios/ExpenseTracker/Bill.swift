import Foundation
import SwiftData
import UserNotifications

/// A payment still to make by a due date, like a gas bill. It doesn't come out of any balance until
/// it's marked as paid, which adds an ordinary expense. A monthly bill then moves on to next month.
@Model
final class Bill {
    var amount: Decimal
    var categoryName: String
    var note: String
    var accountName: String
    /// The first due date. Later ones are counted from it, so a bill due on the 31st comes back to
    /// the 31st after a shorter month instead of drifting to the 28th.
    var firstDueDate: Date
    /// How many times a monthly bill has been paid. A one-off bill is removed when paid instead.
    var paidCount: Int
    var repeatsMonthly: Bool
    /// Sends a notification the day before and on the due day.
    var remindsMe: Bool

    init(amount: Decimal, categoryName: String, note: String, account: BalanceAccount, dueDate: Date, repeatsMonthly: Bool, remindsMe: Bool) {
        self.amount = amount
        self.categoryName = categoryName
        self.note = note
        self.accountName = account.rawValue
        self.firstDueDate = dueDate
        self.paidCount = 0
        self.repeatsMonthly = repeatsMonthly
        self.remindsMe = remindsMe
    }

    var account: BalanceAccount {
        BalanceAccount(rawValue: accountName) ?? .main
    }

    var title: String {
        note.isEmpty ? categoryName : note
    }

    /// When the next payment is due.
    func dueDate(calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: paidCount, to: firstDueDate) ?? firstDueDate
    }

    /// Setting a new due date counts later months from it.
    func reschedule(to date: Date) {
        firstDueDate = date
        paidCount = 0
    }

    /// Whole days from `date` to the due day: negative once it's overdue, and 0 on the day.
    func daysUntilDue(at date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: dueDate(calendar: calendar))).day ?? 0
    }

    /// Adds the payment as an expense dated `date`, out of the bill's account. A monthly bill moves on
    /// to its next due date, and any other bill is removed.
    @discardableResult
    func pay(in context: ModelContext, at date: Date) -> Expense {
        let expense = Expense(amount: amount, categoryName: categoryName, note: note, date: date, account: account)
        context.insert(expense)
        if repeatsMonthly {
            paidCount += 1
        } else {
            context.delete(self)
        }
        return expense
    }
}

extension Array where Element == Bill {
    /// Soonest first.
    var byDueDate: [Bill] {
        sorted { $0.dueDate() < $1.dueDate() }
    }

    /// The next payment of each bill paid from `account`.
    func total(from account: BalanceAccount) -> Decimal {
        filter { $0.account == account }.reduce(0) { $0 + $1.amount }
    }

    /// Each bill's next payment, which the budget sets aside.
    var budgetBills: [BudgetSpending] {
        map { BudgetSpending(date: $0.dueDate(), amount: $0.amount) }
    }

    var reminders: [BillReminder] {
        filter(\.remindsMe).map { BillReminder(title: $0.title, amount: $0.amount, dueDate: $0.dueDate()) }
    }
}

/// What a bill's notifications say and when they go off.
struct BillReminder: Hashable {
    let title: String
    let amount: Decimal
    let dueDate: Date
}

/// One notification for a bill.
struct BillAlert: Equatable {
    let date: Date
    let title: String
    let body: String
}

/// Keeps the scheduled notifications in step with the bills. Every change replaces all of them, so a
/// paid, edited or deleted bill never leaves an old one behind.
enum BillReminders {
    private static let identifierPrefix = "bill-"
    private static let hour = 9

    /// At 9 in the morning the day before and on the due day, leaving out times already past.
    static func alerts(for reminders: [BillReminder], at now: Date, calendar: Calendar = .current) -> [BillAlert] {
        reminders.flatMap { reminder -> [BillAlert] in
            let dueDay = calendar.startOfDay(for: reminder.dueDate)
            let amount = reminder.amount.euros
            return [(-1, "due tomorrow"), (0, "due today")].compactMap { offset, when in
                guard let day = calendar.date(byAdding: .day, value: offset, to: dueDay),
                      let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                      date > now else { return nil }
                return BillAlert(date: date, title: "\(reminder.title) \(when)", body: "\(amount) to pay")
            }
        }
    }

    /// Asks for permission the first time there's a reminder to send. UI tests leave notifications alone.
    static func schedule(_ reminders: [BillReminder]) async {
        guard !ProcessInfo.processInfo.arguments.contains("-uiTesting") else { return }
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)

        let alerts = alerts(for: reminders, at: .now)
        guard !alerts.isEmpty, (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        for (index, alert) in alerts.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: alert.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "\(identifierPrefix)\(index)", content: content, trigger: trigger))
        }
    }
}
