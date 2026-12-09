import Foundation
import UserNotifications

enum ReminderScheduler {
    /// GUESS: three gentle nudges a day. Smart "you've been still" reminders can come later.
    private static let slots: [(hour: Int, body: String)] = [
        (11, "Pip is stretching. Fancy a quick walk before lunch? 🐾"),
        (15, "Afternoon slump? A 10 minute stroll gets Pip's tail wagging."),
        (19, "Pip is almost full! A few more steps before bed?"),
    ]

    static func requestAndSchedule() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }
        center.removePendingNotificationRequests(withIdentifiers: slots.map { "pip-\($0.hour)" })
        for slot in slots {
            let content = UNMutableNotificationContent()
            content.title = "Pip"
            content.body = slot.body
            content.sound = .default
            var date = DateComponents()
            date.hour = slot.hour
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "pip-\(slot.hour)", content: content, trigger: trigger))
        }
        UserDefaults.standard.set(true, forKey: Keys.remindersOn)
        return true
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: slots.map { "pip-\($0.hour)" })
        UserDefaults.standard.set(false, forKey: Keys.remindersOn)
    }
}
