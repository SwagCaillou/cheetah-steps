import SwiftUI

/// The characters you can pick for the home screen. Pip is always there; the others unlock.
enum Friend: String, CaseIterable, Identifiable {
    case pip, terry

    var id: String { rawValue }

    var name: String {
        switch self {
        case .pip: "Pip"
        case .terry: "Terry"
        }
    }

    var fullName: String {
        switch self {
        case .pip: String(localized: "Pip the Cheetah")
        case .terry: String(localized: "Terry the Turtle")
        }
    }

    var unlockHint: String {
        switch self {
        case .pip: ""
        case .terry: String(localized: "Reach your daily goal once to unlock")
        }
    }

    /// The standing picture (used for the fill, the cards and the share card).
    var sittingAsset: String {
        switch self {
        case .pip: "PipSitting"
        case .terry: "TerryTop"
        }
    }

    var sittingAspect: CGFloat {
        switch self {
        case .pip: PipStyle.sittingAspect
        case .terry: 600.0 / 727.0
        }
    }

    /// Cheering pose for the share card: a mask shape and an outline layer drawn on top.
    var cheerShapeAsset: String {
        switch self {
        case .pip: "PipCheerShape"
        case .terry: "TerryTop"
        }
    }

    var cheerLinesAsset: String {
        switch self {
        case .pip: "PipCheerLines"
        case .terry: "TerryTopLines"
        }
    }

    var cheerAspect: CGFloat {
        switch self {
        case .pip: 500.0 / 619.0
        case .terry: 600.0 / 727.0
        }
    }
}
