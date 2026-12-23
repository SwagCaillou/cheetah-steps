import Foundation
import SwiftData
import SwiftUI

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

    /// Added after onboarding was finished. The practice activity from onboarding isn't.
    /// With no finish time saved (people who onboarded on an older version), every activity counts.
    func isAdded(afterOnboardingAt onboardedAt: Double) -> Bool {
        (addedAt ?? date).timeIntervalSince1970 > onboardedAt
    }
    var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    /// Walks logged before walking switched to minutes hold a step count.
    var isLegacyWalkSteps: Bool { kind == .walking && unitRaw != "min" }

    var amountText: String {
        if isLegacyWalkSteps { return String(localized: "\(Int(amount).formatted()) steps") }
        switch kind.measure {
        case .steps: return String(localized: "\(Int(amount).formatted()) steps")
        case .distance: return String(format: "%.1f %@", amount, unit.short)
        case .minutes: return String(localized: "\(Int(amount)) min")
        }
    }
}

extension ActivityEntry {
    /// Second line of a log row, like "30 min · ≈3,000 steps".
    var detailText: String {
        isLegacyWalkSteps ? amountText : String(localized: "\(amountText) · ≈\(steps.formatted()) steps")
    }
}
