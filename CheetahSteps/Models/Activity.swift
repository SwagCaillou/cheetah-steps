import Foundation
import SwiftData
import SwiftUI

enum ActivityKind: String, Codable, CaseIterable, Identifiable {
    case walking, running

    var id: String { rawValue }
    var title: String { self == .walking ? "Walking" : "Running" }
    var verb: String { self == .walking ? "WALK" : "RUN" }
    var symbol: String { self == .walking ? "figure.walk" : "figure.run" }
    var color: Color { self == .walking ? Theme.sprint : Theme.runGreen }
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

    static func steps(running distance: Double, unit: DistanceUnit) -> Int {
        Int((distance * unit.meters / 1000 * runningStepsPerKm).rounded())
    }
}

/// One manual log ("Walking 2,500 steps" or "Running 1.5 mi").
@Model
final class ActivityEntry {
    var date: Date
    var kindRaw: String
    /// Steps for walking, distance (in `unitRaw`) for running.
    var amount: Double
    var unitRaw: String
    /// Step-equivalent used for goal progress.
    var steps: Int

    init(kind: ActivityKind, amount: Double, unit: DistanceUnit, date: Date = .now) {
        self.date = date
        self.kindRaw = kind.rawValue
        self.amount = amount
        self.unitRaw = unit.rawValue
        self.steps = kind == .walking ? Int(amount) : StepMath.steps(running: amount, unit: unit)
    }

    var kind: ActivityKind { ActivityKind(rawValue: kindRaw) ?? .walking }
    var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    var amountText: String {
        switch kind {
        case .walking: return "\(Int(amount).formatted()) steps"
        case .running: return String(format: "%.1f %@", amount, unit.short)
        }
    }
}
