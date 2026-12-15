import SwiftUI
import UIKit

enum Theme {
    // Pip's coat (sampled from the reference clipart)
    static let gold = Color(red: 0.99, green: 0.78, blue: 0.36)
    static let goldDeep = Color(red: 0.93, green: 0.62, blue: 0.24)
    static let cream = Color(red: 1.0, green: 0.95, blue: 0.80)
    static let outline = Color(red: 0.40, green: 0.23, blue: 0.12)
    static let earBrown = Color(red: 0.47, green: 0.29, blue: 0.16)
    static let spot = Color(red: 0.62, green: 0.40, blue: 0.19)
    static let blush = Color(red: 0.98, green: 0.70, blue: 0.64)

    // App palette
    static let sprint = Color(red: 1.0, green: 0.55, blue: 0.16)      // primary accent (walking)
    static let runGreen = Color(red: 0.24, green: 0.74, blue: 0.52)   // running accent
    static let savannaTop = Color(red: 1.0, green: 0.70, blue: 0.28)
    static let savannaBottom = Color(red: 0.98, green: 0.48, blue: 0.20)
    static let ink = Color(red: 0.14, green: 0.15, blue: 0.19)
    static let silhouette = Color(red: 0.92, green: 0.92, blue: 0.93)
    static let background = Color(red: 1.0, green: 0.99, blue: 0.97)
    static let card = Color(red: 0.97, green: 0.96, blue: 0.94)
    static let lilac = Color(red: 0.62, green: 0.60, blue: 0.86)

    static var savanna: LinearGradient {
        LinearGradient(colors: [savannaTop, savannaBottom], startPoint: .top, endPoint: .bottom)
    }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// Dark pill button used for every primary call to action.
struct PillButtonStyle: ButtonStyle {
    var color: Color = Theme.ink
    var textColor: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(17, .heavy))
            .foregroundStyle(textColor)
            .padding(.horizontal, 34)
            .padding(.vertical, 17)
            .background(Capsule().fill(color))
            .contentShape(Capsule())
            .shadow(color: color.opacity(0.25), radius: 10, y: 6)
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

/// Small squish on press for icon buttons and cards.
struct SquishStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // The whole button is tappable, padding and see-through parts included, not just its text.
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

/// Like `.plain`, but the whole button is tappable (the full pill, row or card), not only the
/// text or picture inside it. Use it instead of `.plain` everywhere.
struct TapAreaStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

/// "SKIP" / "DONE" text button in the top-right of onboarding pages.
struct CornerTextButton: View {
    var title: String
    var color: Color = .secondary
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.rounded(12, .heavy))
                .tracking(1)
                .foregroundStyle(color)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
        }
        .buttonStyle(SquishStyle())
    }
}
