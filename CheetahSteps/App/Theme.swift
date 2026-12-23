import SwiftUI
import UIKit
import CoreText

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

extension Theme {
    // Soft, squishy surfaces
    /// The darker rim under white buttons and cards that makes them look pressable.
    static let lip = Color(red: 0.91, green: 0.86, blue: 0.80)
    /// Warm brown for soft shadows (never plain black, which looks dirty on cream).
    static let shadow = Color(red: 0.36, green: 0.22, blue: 0.10)
    /// Orange text that is easy to read on white and cream.
    static let brandText = Color(hex: 0xA84B08)
    /// Soft orange behind `brandText`.
    static let brandTint = Color(hex: 0xFFE6CC)
    /// Empty part of progress bars.
    static let track = Color(red: 0.93, green: 0.90, blue: 0.86)
}

extension Color {
    /// This color mixed with another one (fraction 0 = this color, 1 = the other).
    func blended(with other: Color, _ fraction: Double) -> Color {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        UIColor(self).getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        UIColor(other).getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let f = CGFloat(min(max(fraction, 0), 1))
        return Color(red: r1 + (r2 - r1) * f, green: g1 + (g2 - g1) * f, blue: b1 + (b2 - b1) * f,
                     opacity: a1 + (a2 - a1) * f)
    }
}

// MARK: Font

/// The app's one friendly font: Nunito (free to use under the SIL Open Font License, see
/// Fonts/Nunito-OFL.txt). The files are registered the first time any text asks for the font.
enum AppFont {
    static let isReady: Bool = {
        var urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        urls += Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? []
        for url in urls where url.lastPathComponent.hasPrefix("Nunito") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        // If the files are missing for any reason, keep the system's rounded font instead.
        return UIFont(name: "Nunito-Bold", size: 12) != nil
    }()

    static func name(for weight: Font.Weight) -> String {
        switch weight {
        case .black: "Nunito-Black"
        case .heavy: "Nunito-ExtraBold"
        case .bold: "Nunito-Bold"
        case .semibold: "Nunito-SemiBold"
        case .medium: "Nunito-Medium"
        default: "Nunito-Regular"
        }
    }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        guard AppFont.isReady else { return .system(size: size, weight: weight, design: .rounded) }
        return .custom(AppFont.name(for: weight), fixedSize: size)
    }
}

// MARK: Buttons

/// A pill or circle face with a soft top shine and a light rim, used by the squishy buttons.
struct SquishyFace<S: InsettableShape>: View {
    var shape: S
    var color: Color
    var shine: Double = 0.28

    var body: some View {
        shape.fill(color)
            .overlay(shape.fill(LinearGradient(colors: [.white.opacity(shine), .white.opacity(0)],
                                               startPoint: .top, endPoint: .center)))
            .overlay(shape.strokeBorder(.white.opacity(0.35), lineWidth: 1))
    }
}

/// Big pill button used for every primary call to action. It sits on a darker lip and sinks into
/// it when pressed, like a soft rubber key. Same size as the old flat pill.
struct PillButtonStyle: ButtonStyle {
    var color: Color = Theme.ink
    var textColor: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .font(.rounded(17, .heavy))
            .foregroundStyle(textColor)
            .padding(.horizontal, 34)
            .padding(.vertical, 15)
            .background(SquishyFace(shape: Capsule(), color: color))
            .offset(y: pressed ? 3 : 0)
            .background(
                Capsule().fill(color).overlay(Capsule().fill(.black.opacity(0.16))).offset(y: 4)
            )
            .padding(.bottom, 4)
            .contentShape(Capsule())
            .shadow(color: color.opacity(pressed ? 0.18 : 0.3), radius: pressed ? 4 : 10, y: pressed ? 3 : 7)
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
    }
}

/// Soft white button (top bar pills and circles, chips): a white face on a thin tan lip with a
/// warm shadow. Pressing sinks the face into the lip with a little squish.
struct SoftButtonStyle<S: InsettableShape>: ButtonStyle {
    var shape: S
    var fill: Color = .white
    var lip: Color = Theme.lip

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .background(SquishyFace(shape: shape, color: fill, shine: 0))
            .offset(y: pressed ? 2 : 0)
            .background(shape.fill(lip).offset(y: 2.5))
            .padding(.bottom, 2.5)
            .contentShape(shape)
            .shadow(color: Theme.shadow.opacity(pressed ? 0.06 : 0.12), radius: pressed ? 2 : 6, y: pressed ? 1 : 4)
            .scaleEffect(pressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pressed)
    }
}

/// Small squish on press for icon buttons and cards.
struct SquishStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // The whole button is tappable, padding and see-through parts included, not just its text.
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.45), value: configuration.isPressed)
    }
}

// MARK: Icons

/// The app's own little icons (Assets: Icon...). One-color icons take the text color;
/// the colored ones (flame, crown, heart, lock, flag) keep their own colors.
enum AppIcon: String {
    case check = "IconCheck", close = "IconClose", crown = "IconCrown", flag = "IconFlag"
    case flame = "IconFlame", heart = "IconHeart", lock = "IconLock", menu = "IconMenu"
    case paw = "IconPaw", plus = "IconPlus", share = "IconShare", sparkle = "IconSparkle"
}

struct IconView: View {
    var icon: AppIcon
    var size: CGFloat = 18

    init(_ icon: AppIcon, size: CGFloat = 18) {
        self.icon = icon
        self.size = size
    }

    var body: some View {
        Image(icon.rawValue)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A soft white surface for cards: white, rounded, with a warm shadow and a faint lip.
struct SoftCard: ViewModifier {
    var radius: CGFloat = 26
    var fill: Color = .white

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .background(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(Theme.lip.opacity(0.6))
                            .offset(y: 2)
                    )
                    .shadow(color: Theme.shadow.opacity(0.08), radius: 12, y: 6)
            }
    }
}

extension View {
    func softCard(radius: CGFloat = 26, fill: Color = .white) -> some View {
        modifier(SoftCard(radius: radius, fill: fill))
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
