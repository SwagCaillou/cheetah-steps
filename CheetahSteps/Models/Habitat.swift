import SwiftUI

/// Backgrounds for the home screen and the share card. There is no default: each one unlocks with a milestone.
enum Habitat: String, CaseIterable, Identifiable {
    case pond, savanna, beach, jungle, snow, night

    var id: String { rawValue }

    var name: String {
        switch self {
        case .pond: String(localized: "Pond")
        case .savanna: String(localized: "Savanna")
        case .beach: String(localized: "Beach")
        case .jungle: String(localized: "Jungle")
        case .snow: String(localized: "Snowy Mountain")
        case .night: String(localized: "Night Sky")
        }
    }

    var asset: String {
        switch self {
        case .pond: "HabitatPond"
        case .savanna: "HabitatSavanna"
        case .beach: "HabitatBeach"
        case .jungle: "HabitatJungle"
        case .snow: "HabitatSnow"
        case .night: "HabitatNight"
        }
    }

    /// Dark skies need light text on top.
    var isDark: Bool { self == .night }
    /// Dark ground needs light text at the bottom.
    var hasDarkGround: Bool { self == .savanna || self == .jungle || self == .night }

    // MARK: Milestones (change the numbers here)

    /// firstActivity: Pond, for the first activity you add after onboarding.
    /// friendJoined: Jungle, when a friend installs the app and enters your invite code.
    enum Measure { case goalDays, pipStreak, totalSteps, firstActivity, friendJoined }

    var measure: Measure {
        switch self {
        case .pond: .firstActivity
        case .savanna: .pipStreak
        case .jungle: .friendJoined
        case .snow: .totalSteps
        default: .goalDays
        }
    }

    /// Pond and Jungle stay free to use once earned their own way. The rest need Premium.
    var freeToUse: Bool { self == .pond || self == .jungle }

    var target: Int {
        switch self {
        case .pond: 1
        case .savanna: 7
        case .beach: 30
        case .jungle: 1
        case .snow: 500_000
        case .night: 365
        }
    }

    /// What you need to do, shown on the locked card.
    var milestone: String {
        switch measure {
        case .goalDays: String(localized: "Reach your goal on \(target.formatted()) days")
        case .pipStreak: String(localized: "\(target)-day streak with Pip")
        case .totalSteps: String(localized: "Walk \(target.formatted()) steps in total")
        case .firstActivity: String(localized: "Add your first activity")
        case .friendJoined: String(localized: "A friend joins with your invite code")
        }
    }

    /// How far along you are right now (for the progress bar).
    func current(_ stats: MilestoneStats) -> Int {
        switch measure {
        case .goalDays: stats.goalDays
        case .pipStreak: stats.pipStreak
        case .totalSteps: stats.totalSteps
        case .firstActivity: stats.addedActivity ? 1 : 0
        case .friendJoined: stats.friendJoined ? 1 : 0
        }
    }

    func isReached(_ stats: MilestoneStats) -> Bool {
        switch measure {
        case .goalDays: stats.goalDays >= target
        case .pipStreak: stats.bestPipStreak >= target
        case .totalSteps: stats.totalSteps >= target
        case .firstActivity: stats.addedActivity
        case .friendJoined: stats.friendJoined
        }
    }

    func progressText(_ stats: MilestoneStats) -> String {
        let now = min(current(stats), target)
        switch measure {
        case .goalDays: return String(localized: "\(now.formatted()) of \(target.formatted()) goal days")
        case .pipStreak: return String(localized: "\(now) of \(target) days in a row with Pip")
        case .totalSteps: return String(localized: "\(now.formatted()) of \(target.formatted()) steps")
        case .firstActivity: return String(localized: "Use the add button on the home screen")
        case .friendJoined: return String(localized: "Tap to invite a friend")
        }
    }
}

/// Numbers the milestones are measured with.
struct MilestoneStats: Equatable {
    var goalDays = 0
    var totalSteps = 0
    /// Days in a row (ending today or yesterday) that reached the goal with Pip as your friend.
    var pipStreak = 0
    /// The longest such run ever.
    var bestPipStreak = 0
    /// Pond: an activity was added by hand after onboarding (the practice one there doesn't count).
    var addedActivity = false
    /// Jungle: a friend entered your invite code in their own app.
    var friendJoined = false
}

/// Remembers every day's steps and whether the goal was met, so milestones keep counting
/// even after Apple Health's history window moves on. Also remembers which friend was picked when.
enum ProgressLog {
    private struct DayRecord: Codable {
        var steps: Int
        var goalMet: Bool
    }

    private struct FriendChange: Codable {
        var time: Date
        var friend: String
    }

    private static let daysKey = "progressDays"
    private static let friendsKey = "friendChanges"
    private static let startKey = "progressStartDay"
    private static let defaults = UserDefaults.standard

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let d = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }

    private static func loadDays() -> [String: DayRecord] {
        guard let data = defaults.data(forKey: daysKey),
              let days = try? JSONDecoder().decode([String: DayRecord].self, from: data) else { return [:] }
        return days
    }

    private static func loadFriends() -> [FriendChange] {
        guard let data = defaults.data(forKey: friendsKey),
              let list = try? JSONDecoder().decode([FriendChange].self, from: data) else { return [] }
        return list
    }

    /// Call whenever the selected friend changes.
    static func recordFriend(_ friend: Friend) {
        var list = loadFriends()
        if list.last?.friend == friend.rawValue { return }
        list.append(FriendChange(time: .now, friend: friend.rawValue))
        if let data = try? JSONEncoder().encode(list) { defaults.set(data, forKey: friendsKey) }
    }

    /// The friend picked at the end of that day (or right now, for today).
    /// Days before any recorded change count as Pip, since Pip was the only friend back then.
    private static func friend(on day: Date, changes: [FriendChange], calendar: Calendar) -> Friend {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? day
        let last = changes.last { $0.time < end }
        return last.flatMap { Friend(rawValue: $0.friend) } ?? .pip
    }

    /// Saves the latest totals and returns the milestone numbers.
    /// `totals` is steps per day (start of day), Apple Health and manual logs together.
    /// Milestones only count from the day you started using the app: older Apple Health history
    /// never counts. The start is the first day this version ran, or your first hand-added log if earlier.
    private static func startDay(earliestLog: Date?, calendar: Calendar) -> String {
        var start = defaults.string(forKey: startKey) ?? dayKey(.now, calendar: calendar)
        if let earliestLog { start = min(start, dayKey(earliestLog, calendar: calendar)) }
        defaults.set(start, forKey: startKey)
        return start
    }

    static func update(totals: [Date: Int], goal: Int, earliestLog: Date? = nil,
                       calendar: Calendar = .current) -> MilestoneStats {
        let start = startDay(earliestLog: earliestLog, calendar: calendar)
        var days = loadDays()
        let g = max(goal, 1)
        for (day, steps) in totals {
            let key = dayKey(day, calendar: calendar)
            let old = days[key]
            // A goal day stays a goal day, even if the goal is raised later.
            days[key] = DayRecord(steps: steps, goalMet: (old?.goalMet ?? false) || steps >= g)
        }
        if let data = try? JSONEncoder().encode(days) { defaults.set(data, forKey: daysKey) }
        return stats(days: days.filter { $0.key >= start }, calendar: calendar)
    }

    private static func stats(days: [String: DayRecord], calendar: Calendar) -> MilestoneStats {
        var s = MilestoneStats()
        s.goalDays = days.values.filter(\.goalMet).count
        s.totalSteps = days.values.reduce(0) { $0 + max($1.steps, 0) }

        let changes = loadFriends()
        func pipGoalDay(_ day: Date) -> Bool {
            guard days[dayKey(day, calendar: calendar)]?.goalMet == true else { return false }
            return friend(on: day, changes: changes, calendar: calendar) == .pip
        }

        // Current run: today counts once it's reached; otherwise count back from yesterday.
        var day = Date()
        if !pipGoalDay(day) { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        while s.pipStreak < 1000, pipGoalDay(day) {
            s.pipStreak += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }

        // Longest run ever.
        let goalDates = days.filter(\.value.goalMet).keys.sorted().compactMap { key -> Date? in
            let parts = key.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3 else { return nil }
            return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        }
        var best = 0, run = 0
        var previous: Date?
        for date in goalDates {
            if friend(on: date, changes: changes, calendar: calendar) != .pip { run = 0; previous = nil; continue }
            if let previous, let next = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(next, inSameDayAs: date) {
                run += 1
            } else {
                run = 1
            }
            previous = date
            best = max(best, run)
        }
        s.bestPipStreak = max(best, s.pipStreak)
        return s
    }
}

