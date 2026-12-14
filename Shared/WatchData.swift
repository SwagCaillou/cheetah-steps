import Foundation

// The few pieces of data the iPhone app, the watch app and the watch face badge pass around.

/// What the iPhone tells the watch about today. Sent whenever it changes.
struct WatchSnapshot: Codable, Equatable {
    /// Start of the day these numbers belong to.
    var day: Date
    var goal: Int
    /// Steps Apple Health counted today, as the iPhone sees them.
    var healthSteps: Int
    /// Today's hand-added activities in the order they were added (same activity back to back merged).
    var manual: [WatchStripe]
    /// Watch adds the iPhone has already saved, so the watch stops counting them itself.
    var appliedWatchIDs: [String]
    var streak: Int
    var friend: String
    var isPremium: Bool
    var unitRaw: String
}

struct WatchStripe: Codable, Equatable {
    var kindRaw: String
    var steps: Int

    var kind: ActivityKind { ActivityKind(rawValue: kindRaw) ?? .walking }
}

/// An activity added on the watch. The iPhone saves it with the rest of the logs.
struct WatchEntry: Codable, Equatable, Identifiable {
    var id: String
    var kindRaw: String
    /// Minutes, or distance in `unitRaw` for running.
    var amount: Double
    var unitRaw: String
    var date: Date
    var steps: Int

    var kind: ActivityKind { ActivityKind(rawValue: kindRaw) ?? .walking }
    var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    static let userInfoKey = "watchEntry"

    var userInfo: [String: Any] {
        guard let data = try? JSONEncoder().encode(self) else { return [:] }
        return [Self.userInfoKey: data]
    }

    init(kind: ActivityKind, amount: Double, unit: DistanceUnit, date: Date = .now) {
        id = UUID().uuidString
        kindRaw = kind.rawValue
        self.amount = amount
        unitRaw = unit.rawValue
        self.date = date
        steps = StepMath.steps(kind: kind, amount: amount, unit: unit)
    }

    init?(userInfo: [String: Any]) {
        guard let data = userInfo[Self.userInfoKey] as? Data,
              let entry = try? JSONDecoder().decode(WatchEntry.self, from: data) else { return nil }
        self = entry
    }
}

/// What the watch face badge shows. The watch app saves it where the badge can read it.
struct BadgeData: Codable, Equatable {
    var day: Date
    var steps: Int
    /// The hand-added part of `steps`, so the badge can add fresh Apple Health steps on its own.
    var manualSteps: Int
    var goal: Int
    var friend: String
    var isPremium: Bool

    static let appGroup = "group.com.shahpour.cheetahsteps"
    static let storageKey = "badgeData"

    static func load() -> BadgeData? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(BadgeData.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.appGroup)?.set(data, forKey: Self.storageKey)
    }

    var progress: Double { Double(steps) / Double(max(goal, 1)) }
    var percent: Int { Int((progress * 100).rounded()) }
}
