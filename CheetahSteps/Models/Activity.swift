import Foundation
import SwiftData
import SwiftUI

/// How an activity is logged by hand.
enum ActivityMeasure {
    case steps, distance, minutes
}

/// The five activities, in the order they appear in the home-screen row.
enum ActivityKind: String, Codable, CaseIterable, Identifiable {
    case walking, running, cycling, swimming, dancing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .walking: "Walking"
        case .running: "Running"
        case .cycling: "Cycling"
        case .swimming: "Swimming"
        case .dancing: "Dancing"
        }
    }

    var verb: String {
        switch self {
        case .walking: "WALK"
        case .running: "RUN"
        case .cycling: "CYCLE"
        case .swimming: "SWIM"
        case .dancing: "DANCE"
        }
    }

    var symbol: String {
        switch self {
        case .walking: "figure.walk"
        case .running: "figure.run"
        case .cycling: "figure.outdoor.cycle"
        case .swimming: "figure.pool.swim"
        case .dancing: "figure.dance"
        }
    }

    /// Stripe color inside Pip (owner's palette).
    var color: Color {
        switch self {
        case .walking: Color(hex: 0xF5D77E)   // soft sunshine yellow
        case .running: Color(hex: 0x91C788)   // meadow green
        case .cycling: Color(hex: 0x82B7DC)   // powder blue
        case .swimming: Color(hex: 0x65C9C1)  // soft turquoise
        case .dancing: Color(hex: 0xD99ABF)   // dusty pink
        }
    }

    var measure: ActivityMeasure {
        switch self {
        case .running: .distance
        case .walking, .cycling, .swimming, .dancing: .minutes
        }
    }

    /// Step conversion for time-based activities (owner's rates).
    var stepsPerMinute: Double {
        switch self {
        case .cycling, .swimming: 170
        case .walking, .dancing: 100
        case .running: 0
        }
    }
}

enum DistanceUnit: String, CaseIterable, Identifiable {
    case miles, kilometers

    var id: String { rawValue }
    var short: String { self == .miles ? "mi" : "km" }
    var title: String { self == .miles ? "Miles (mi)" : "Kilometers (km)" }
    var meters: Double { self == .miles ? 1609.344 : 1000 }
}

enum StepMath {
    /// GUESS: an average running stride is about 1 m, so roughly 1,000 steps per km (~1,600 per mile).
    /// Running distance is converted with this so it can fill Pip alongside walking steps.
    static let runningStepsPerKm: Double = 1000

    /// Most steps that can be added by hand in one day (stops cheating).
    static let dailyManualCap = 80_000

    static func steps(running distance: Double, unit: DistanceUnit) -> Int {
        Int((distance * unit.meters / 1000 * runningStepsPerKm).rounded())
    }

    /// Step-equivalent of any manual log.
    static func steps(kind: ActivityKind, amount: Double, unit: DistanceUnit) -> Int {
        switch kind.measure {
        case .steps: return Int(amount)
        case .distance: return steps(running: amount, unit: unit)
        case .minutes: return Int((amount * kind.stepsPerMinute).rounded())
        }
    }
}

/// One manual log ("Walking 2,500 steps", "Running 1.5 mi", "Dancing 20 min").
@Model
final class ActivityEntry {
    var date: Date
    var kindRaw: String
    /// Steps for walking, distance (in `unitRaw`) for running, minutes for cycling/swimming/dancing.
    var amount: Double
    var unitRaw: String
    /// Step-equivalent used for goal progress.
    var steps: Int
    /// When the log was made. Empty for logs made before this was tracked.
    var addedAt: Date?

    init(kind: ActivityKind, amount: Double, unit: DistanceUnit, date: Date = .now) {
        self.date = date
        self.addedAt = .now
        self.kindRaw = kind.rawValue
        self.amount = amount
        // Walks are logged in minutes now; "min" also tells them apart from older walks logged in steps.
        self.unitRaw = kind == .walking ? "min" : unit.rawValue
        self.steps = StepMath.steps(kind: kind, amount: amount, unit: unit)
    }

    var kind: ActivityKind { ActivityKind(rawValue: kindRaw) ?? .walking }

    /// Added later for an earlier day from the calendar. These show in the calendar and charts,
    /// but never count toward milestones (no making progress retroactively).
    var isBackfilled: Bool {
        guard let addedAt else { return false }
        return !Calendar.current.isDate(addedAt, inSameDayAs: date)
    }
    var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    /// Walks logged before walking switched to minutes hold a step count.
    var isLegacyWalkSteps: Bool { kind == .walking && unitRaw != "min" }

    var amountText: String {
        if isLegacyWalkSteps { return "\(Int(amount).formatted()) steps" }
        switch kind.measure {
        case .steps: return "\(Int(amount).formatted()) steps"
        case .distance: return String(format: "%.1f %@", amount, unit.short)
        case .minutes: return "\(Int(amount)) min"
        }
    }
}

extension ActivityEntry {
    /// Second line of a log row, like "30 min · ≈3,000 steps".
    var detailText: String {
        isLegacyWalkSteps ? amountText : "\(amountText) · ≈\(steps.formatted()) steps"
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
