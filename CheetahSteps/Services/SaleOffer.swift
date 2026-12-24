import Foundation

/// When Pip's golden ticket comes up: a popup for free members with Lifetime for less.
///
/// The first one comes 3 to 5 days after onboarding (which ends with the paywall), and each next one
/// 3 to 5 days after the last. The number of days is picked at random every time. HomeView shows it
/// when the app is opened, never in the same visit as another popup, and never to Premium members.
enum SaleOffer {
    /// Change these to show the popup more or less often.
    static let daysBetween = 3...5

    /// The first moment the next popup may show.
    static var nextDate: Date {
        Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: Keys.nextDealAt))
    }

    /// Is it time? The very first question only starts the clock.
    static func isDue(now: Date = .now) -> Bool {
        let saved = UserDefaults.standard.double(forKey: Keys.nextDealAt)
        let farthest = now.addingTimeInterval(Double(daysBetween.upperBound + 1) * 86_400)
        // Never set, or impossibly far away (the iPhone's date was changed): start again from today.
        guard saved > 0, nextDate <= farthest else {
            scheduleNext(after: now)
            return false
        }
        return now >= nextDate
    }

    /// Starts the wait for the next popup.
    static func scheduleNext(after now: Date = .now) {
        let calendar = Calendar.current
        let days = Int.random(in: daysBetween)
        // From the start of that day on, so someone who opens the app every morning isn't a day late.
        let next = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: now))
            ?? now.addingTimeInterval(Double(days) * 86_400)
        UserDefaults.standard.set(next.timeIntervalSince1970, forKey: Keys.nextDealAt)
    }
}
