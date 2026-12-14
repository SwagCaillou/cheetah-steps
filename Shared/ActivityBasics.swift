import Foundation
import SwiftUI

// Shared by the iPhone app, the watch app and the watch face badge.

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
        case .walking: String(localized: "Walking")
        case .running: String(localized: "Running")
        case .cycling: String(localized: "Cycling")
        case .swimming: String(localized: "Swimming")
        case .dancing: String(localized: "Dancing")
        }
    }

    var verb: String {
        switch self {
        case .walking: String(localized: "WALK")
        case .running: String(localized: "RUN")
        case .cycling: String(localized: "CYCLE")
        case .swimming: String(localized: "SWIM")
        case .dancing: String(localized: "DANCE")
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
    var title: String { self == .miles ? String(localized: "Miles (mi)") : String(localized: "Kilometers (km)") }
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

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
