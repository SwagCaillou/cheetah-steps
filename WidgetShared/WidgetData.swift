import Foundation
import SwiftUI

// Shared by the iPhone app and its Home Screen / Lock Screen widgets.
// The app saves today's numbers in the shared App Group box; the widgets read them,
// and the quick add buttons leave new activities there for the app to save.

/// Today's progress, as the iPhone app last saw it.
struct TodayWidgetData: Codable, Equatable {
    /// Start of the day these numbers belong to.
    var day: Date
    var goal: Int
    /// Steps Apple Health counted today.
    var healthSteps: Int
    /// Today's hand-added activities in the order they were added (same activity back to back merged).
    var manual: [WatchStripe]
    var streak: Int
    /// "pip" or "terry".
    var friend: String
    /// Raw name of the chosen habitat ("pond", "savanna"...), empty for the plain background.
    var habitat: String
    var isPremium: Bool
    var unitRaw: String

    static let storageKey = "todayWidgetData"
    static let pendingKey = "widgetPendingAdds"
    static var shared: UserDefaults? { UserDefaults(suiteName: BadgeData.appGroup) }

    static let sample = TodayWidgetData(
        day: Calendar.current.startOfDay(for: .now), goal: 10_000, healthSteps: 3_000,
        manual: [WatchStripe(kindRaw: "running", steps: 1_900), WatchStripe(kindRaw: "dancing", steps: 1_340)],
        streak: 12, friend: "pip", habitat: "savanna", isPremium: true, unitRaw: "kilometers")

    /// Used before the app has saved anything (it saves as soon as it opens).
    static var empty: TodayWidgetData {
        TodayWidgetData(day: Calendar.current.startOfDay(for: .now), goal: 8_000, healthSteps: 0, manual: [],
                        streak: 0, friend: "pip", habitat: "", isPremium: false, unitRaw: "miles")
    }

    static func load() -> TodayWidgetData? {
        guard let data = shared?.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(TodayWidgetData.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        Self.shared?.set(data, forKey: Self.storageKey)
    }

    var isToday: Bool { Calendar.current.isDateInToday(day) }
    var manualSteps: Int { manual.reduce(0) { $0 + $1.steps } }
    var steps: Int { healthSteps + manualSteps }
    var progress: Double { Double(steps) / Double(max(goal, 1)) }
    var percent: Int { Int((progress * 100).rounded()) }
    var stepsToGo: Int { max(goal - steps, 0) }
    var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    /// The same numbers moved to a new day: nothing added yet, Apple Health starts again.
    func freshDay() -> TodayWidgetData {
        var copy = self
        copy.day = Calendar.current.startOfDay(for: .now)
        copy.healthSteps = 0
        copy.manual = []
        return copy
    }

    /// Colored stripes for Pip, bottom first: Apple Health steps (as walking), then each activity.
    var stripes: [(color: Color, amount: Double)] {
        let g = Double(max(goal, 1))
        var list: [(color: Color, amount: Double)] = []
        if healthSteps > 0 { list.append((ActivityKind.walking.color, Double(healthSteps) / g)) }
        for stripe in manual where stripe.steps > 0 {
            list.append((stripe.kind.color, Double(stripe.steps) / g))
        }
        return list
    }

    /// Activities done today, in the app's usual order.
    var kinds: [ActivityKind] {
        var done = Set(manual.map(\.kind))
        if healthSteps > 0 { done.insert(.walking) }
        return ActivityKind.allCases.filter { done.contains($0) }
    }
}

/// Activities added with the widget's quick add buttons, waiting for the app to save them.
enum WidgetInbox {
    static func load() -> [WatchEntry] {
        guard let data = TodayWidgetData.shared?.data(forKey: TodayWidgetData.pendingKey) else { return [] }
        return (try? JSONDecoder().decode([WatchEntry].self, from: data)) ?? []
    }

    static func save(_ entries: [WatchEntry]) {
        TodayWidgetData.shared?.set(try? JSONEncoder().encode(entries), forKey: TodayWidgetData.pendingKey)
    }

    /// Takes everything out of the inbox (the app calls this, then saves them).
    static func takeAll() -> [WatchEntry] {
        let entries = load()
        if !entries.isEmpty { save([]) }
        return entries
    }
}

/// The ready-made amounts on the quick add widget.
enum QuickAddChoice: String, CaseIterable, Identifiable {
    case walk, run, dance

    var id: String { rawValue }

    var kind: ActivityKind {
        switch self {
        case .walk: .walking
        case .run: .running
        case .dance: .dancing
        }
    }

    /// Minutes, or one mile / one kilometer for running.
    func amount(unit: DistanceUnit) -> Double {
        switch self {
        case .walk, .dance: 10
        case .run: 1
        }
    }

    func label(unit: DistanceUnit) -> String {
        switch self {
        case .walk: String(localized: "+10 min")
        case .run: unit == .miles ? String(localized: "+1 mi") : String(localized: "+1 km")
        case .dance: String(localized: "+10 min")
        }
    }
}
