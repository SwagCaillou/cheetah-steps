import Foundation
import UserNotifications

enum ReminderScheduler {
    /// GUESS: three gentle nudges a day. Smart "you've been still" reminders can come later.
    private static let slots: [(hour: Int, body: String)] = [
        (11, String(localized: "Pip is stretching. Fancy a quick walk before lunch? 🐾")),
        (15, String(localized: "Afternoon slump? A 10 minute stroll gets Pip's tail wagging.")),
        (19, String(localized: "Pip is almost full! A few more steps before bed?")),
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
            if let attachment = iconAttachment(id: slot.hour) { content.attachments = [attachment] }
            var date = DateComponents()
            date.hour = slot.hour
            let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "pip-\(slot.hour)", content: content, trigger: trigger))
        }
        UserDefaults.standard.set(true, forKey: Keys.remindersOn)
        return true
    }

    /// Re-creates the reminders (with the current icon picture) if the user turned them on.
    static func refreshIfEnabled() async {
        guard UserDefaults.standard.bool(forKey: Keys.remindersOn) else { return }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
        _ = await requestAndSchedule()
    }

    /// The app icon as a small picture on the reminder. iOS moves the file it is given,
    /// so each reminder gets its own copy.
    private static func iconAttachment(id: Int) -> UNNotificationAttachment? {
        guard let source = Bundle.main.url(forResource: "pip-notification", withExtension: "png") else { return nil }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("pip-icon-\(id).png")
        try? FileManager.default.removeItem(at: copy)
        guard (try? FileManager.default.copyItem(at: source, to: copy)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "pip-icon", url: copy, options: nil)
    }

    /// "We'll remind you before it ends": one note the day before a free trial turns into a paid month.
    static func scheduleTrialEndingReminder(trialDays: Int) async {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted, trialDays >= 2 else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your free trial ends tomorrow")
        content.body = String(localized: "Pip hopes you're enjoying Premium! If you'd rather not continue, cancel in Settings › Apple Account › Subscriptions.")
        content.sound = .default
        let seconds = TimeInterval(trialDays - 1) * 24 * 60 * 60
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "trial-ending", content: content, trigger: trigger))
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: slots.map { "pip-\($0.hour)" })
        UserDefaults.standard.set(false, forKey: Keys.remindersOn)
    }
}
