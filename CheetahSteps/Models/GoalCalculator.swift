import Foundation

protocol ChoiceItem: CaseIterable, Identifiable, RawRepresentable where RawValue == String {
    var title: String { get }
    var subtitle: String? { get }
    var symbol: String { get }
}

extension ChoiceItem {
    var id: String { rawValue }
}

enum AgeGroup: String, ChoiceItem {
    case under18, young, middle, senior
    var title: String {
        switch self {
        case .under18: "Under 18"
        case .young: "18 – 39"
        case .middle: "40 – 59"
        case .senior: "60 and up"
        }
    }
    var subtitle: String? { nil }
    var symbol: String {
        switch self {
        case .under18: "leaf"
        case .young: "sun.max"
        case .middle: "sun.haze"
        case .senior: "moon.stars"
        }
    }
}

enum ActivityLevel: String, ChoiceItem {
    case low, medium, high
    var title: String {
        switch self {
        case .low: "Mostly sitting"
        case .medium: "On my feet sometimes"
        case .high: "Very active"
        }
    }
    var subtitle: String? {
        switch self {
        case .low: "Desk days, not many walks"
        case .medium: "Walks or workouts a few times a week"
        case .high: "Workouts or long walks most days"
        }
    }
    var symbol: String {
        switch self {
        case .low: "chair.lounge"
        case .medium: "figure.walk"
        case .high: "figure.run"
        }
    }
}

enum MainFocus: String, ChoiceItem {
    case healthy, weight, training
    var title: String {
        switch self {
        case .healthy: "Feel healthier"
        case .weight: "Lose weight"
        case .training: "Train for a run"
        }
    }
    var subtitle: String? {
        switch self {
        case .healthy: "More energy, better sleep"
        case .weight: "Burn a little extra every day"
        case .training: "Build up to a 5K and beyond"
        }
    }
    var symbol: String {
        switch self {
        case .healthy: "heart"
        case .weight: "scalemass"
        case .training: "flag.checkered"
        }
    }
}

enum GoalCalculator {
    static let commonGoal = 8000

    /// GUESS: a simple, friendly heuristic, not medical advice. Tune freely.
    static func recommended(age: AgeGroup?, activity: ActivityLevel?, focus: MainFocus?) -> Int {
        guard age != nil || activity != nil || focus != nil else { return commonGoal }
        var goal = 7000.0
        switch activity {
        case .low: goal += 0
        case .medium: goal += 1500
        case .high: goal += 3000
        case nil: goal += 1000
        }
        switch focus {
        case .healthy, nil: goal += 0
        case .weight: goal += 2000
        case .training: goal += 3000
        }
        switch age {
        case .under18: goal += 2000
        case .young: goal += 500
        case .middle, nil: goal += 0
        case .senior: goal -= 1500
        }
        return Int((goal / 500).rounded() * 500)
    }
}
