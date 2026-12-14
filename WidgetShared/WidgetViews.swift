import AppIntents
import SwiftUI
import WidgetKit

// What the Home Screen widgets look like. Shared with the app so its screenshot mode can show them.

enum WidgetLinks {
    static let premium = URL(string: "cheetahsteps://premium")!
    static let add = URL(string: "cheetahsteps://add")!
    static let home = URL(string: "cheetahsteps://home")!
}

enum WidgetStyle {
    static let cream = Color(red: 1.0, green: 0.99, blue: 0.97)
    static let creamDeep = Color(red: 0.99, green: 0.93, blue: 0.84)
    static let ink = Color(red: 0.14, green: 0.15, blue: 0.19)
    static let muted = Color(red: 0.50, green: 0.50, blue: 0.54)
    static let orange = Color(hex: 0xFF8C29)
    static let outline = Color(red: 0.40, green: 0.23, blue: 0.12)
    static let grey = Color(red: 0.90, green: 0.90, blue: 0.91)
    static let track = Color(red: 0.92, green: 0.92, blue: 0.93)

    static func habitatAsset(_ raw: String) -> String? {
        switch raw {
        case "pond": "WidgetHabitatPond"
        case "savanna": "WidgetHabitatSavanna"
        case "beach": "WidgetHabitatBeach"
        case "jungle": "WidgetHabitatJungle"
        case "snow": "WidgetHabitatSnow"
        case "night": "WidgetHabitatNight"
        default: nil
        }
    }
}

/// Pip (or Terry) as a still picture: grey, filled from the bottom with flat activity stripes,
/// with the same dark sticker edge as on the app's home screen.
struct WidgetFriendView: View {
    var friend: String
    var stripes: [(color: Color, amount: Double)]
    var outline = true

    private var asset: String { friend == "terry" ? "TerryTop" : "PipSitting" }
    private var aspect: CGFloat { friend == "terry" ? 600.0 / 727.0 : 630.0 / 751.0 }

    var body: some View {
        ZStack {
            Image(asset).renderingMode(.template).resizable().scaledToFit()
                .foregroundStyle(WidgetStyle.grey)
            fill
                .mask { Image(asset).resizable().scaledToFit() }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .modifier(StickerEdge(on: outline))
    }

    private var fill: some View {
        let total = stripes.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 1 ? 1 / total : 1      // past 100%: shrink to fit
        var tops: [Double] = []
        var running = 0.0
        for stripe in stripes {
            running += max(stripe.amount, 0) * scale
            tops.append(running)
        }
        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Tallest first; the stripes below paint over it, leaving a clean stack of bands.
                ForEach(Array(stripes.enumerated()).reversed(), id: \.offset) { index, stripe in
                    Rectangle()
                        .fill(stripe.color)
                        .frame(height: geo.size.height * mapped(tops[index]))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
        }
    }

    /// Pip's art doesn't touch the very top/bottom of its box, so map progress onto the visible body.
    private func mapped(_ p: Double) -> Double {
        if p <= 0.0005 { return 0 }
        if p >= 0.999 { return 1 }
        return friend == "terry" ? p : 0.03 + p * 0.94
    }
}

private struct StickerEdge: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        if on {
            let c = WidgetStyle.outline.opacity(0.9), w: CGFloat = 1.6, d = w * 0.7071
            content.compositingGroup()
                .shadow(color: c, radius: 0, x: w, y: 0)
                .shadow(color: c, radius: 0, x: -w, y: 0)
                .shadow(color: c, radius: 0, x: 0, y: w)
                .shadow(color: c, radius: 0, x: 0, y: -w)
                .shadow(color: c, radius: 0, x: d, y: d)
                .shadow(color: c, radius: 0, x: -d, y: d)
                .shadow(color: c, radius: 0, x: d, y: -d)
                .shadow(color: c, radius: 0, x: -d, y: -d)
        } else {
            content
        }
    }
}

/// A slim bar split into today's activity colors.
struct WidgetActivityBar: View {
    var stripes: [(color: Color, amount: Double)]
    var height: CGFloat = 8

    var body: some View {
        let total = stripes.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 1 ? 1 / total : 1
        GeometryReader { geo in
            HStack(spacing: 0) {
                ForEach(Array(stripes.enumerated()), id: \.offset) { _, stripe in
                    Rectangle().fill(stripe.color)
                        .frame(width: geo.size.width * max(stripe.amount, 0) * scale)
                }
                Spacer(minLength: 0)
            }
            .background(WidgetStyle.track)
            .clipShape(Capsule())
        }
        .frame(height: height)
    }
}

/// The streak flame with a number, like the app's top bar.
struct WidgetStreakBadge: View {
    var streak: Int
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
            Text(streak.formatted())
        }
        .font(.system(size: 13, weight: .heavy, design: .rounded))
        .foregroundStyle(WidgetStyle.orange)
    }
}

// MARK: - B: Pip at home (medium)

/// The background of "Pip at home": the chosen habitat, or the app's warm cream.
struct HomeWidgetBackground: View {
    var data: TodayWidgetData
    var body: some View {
        if data.isPremium, let asset = WidgetStyle.habitatAsset(data.habitat) {
            Image(asset).resizable().scaledToFill()
        } else {
            LinearGradient(colors: [WidgetStyle.cream, WidgetStyle.creamDeep], startPoint: .top, endPoint: .bottom)
        }
    }
}

struct HomeWidgetView: View {
    var data: TodayWidgetData

    var body: some View {
        if data.isPremium {
            unlocked
        } else {
            LockedWidgetContent(title: String(localized: "Pip at home"), friend: data.friend)
        }
    }

    private var unlocked: some View {
        HStack(alignment: .bottom, spacing: 0) {
            WidgetFriendView(friend: data.friend, stripes: data.stripes)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.leading, 18)
                .padding(.top, 12)
                .padding(.bottom, 10)
            Spacer(minLength: 8)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Today")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(WidgetStyle.muted)
                    Spacer(minLength: 4)
                    if data.streak > 0 { WidgetStreakBadge(streak: data.streak) }
                }
                Text(data.steps.formatted())
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(WidgetStyle.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("of \(data.goal.formatted()) steps")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(WidgetStyle.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                WidgetActivityBar(stripes: data.stripes)
                    .padding(.top, 6)
                Group {
                    if data.stepsToGo == 0 {
                        Text("Goal reached!").foregroundStyle(WidgetStyle.orange)
                    } else {
                        Text("\(data.stepsToGo.formatted()) to go").foregroundStyle(WidgetStyle.muted)
                    }
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 4)
            }
            .padding(12)
            .frame(width: 160)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.92)))
            .frame(maxHeight: .infinity)
            .padding(.trailing, 12)
        }
    }
}

// MARK: - C: Quick add (medium)

struct QuickAddWidgetView: View {
    var data: TodayWidgetData
    /// Off in the app's screenshot mode, where the buttons are only pictures.
    var interactive = true

    var body: some View {
        if data.isPremium {
            unlocked
        } else {
            LockedWidgetContent(title: String(localized: "Quick add"), friend: data.friend)
        }
    }

    private var unlocked: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                WidgetFriendView(friend: data.friend, stripes: data.stripes)
                    .frame(height: 64)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(data.steps.formatted())
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(WidgetStyle.ink)
                        Text("/ \(data.goal.formatted())")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(WidgetStyle.muted)
                        Spacer(minLength: 0)
                        if data.streak > 0 { WidgetStreakBadge(streak: data.streak) }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    WidgetActivityBar(stripes: data.stripes)
                }
            }
            HStack(spacing: 8) {
                ForEach(QuickAddChoice.allCases) { choice in
                    if interactive {
                        Button(intent: QuickAddIntent(choice)) { buttonLabel(choice) }
                            .buttonStyle(.plain)
                    } else {
                        buttonLabel(choice)
                    }
                }
                Link(destination: WidgetLinks.add) {
                    pill(color: WidgetStyle.track) {
                        Image(systemName: "plus").font(.system(size: 15, weight: .heavy))
                        Text("More").font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                }
            }
        }
        .padding(14)
    }

    private func buttonLabel(_ choice: QuickAddChoice) -> some View {
        pill(color: choice.kind.color) {
            Image(systemName: choice.kind.symbol).font(.system(size: 15, weight: .bold))
            Text(choice.label(unit: data.unit))
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private func pill<Content: View>(color: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 2) { content() }
            .foregroundStyle(WidgetStyle.ink.opacity(0.85))
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color))
    }
}

// MARK: - Locked (free members)

/// Shown to free members on the Premium widgets. Tapping opens the app's Premium screen.
struct LockedWidgetContent: View {
    var title: String
    var friend: String

    var body: some View {
        HStack(spacing: 14) {
            WidgetFriendView(friend: friend, stripes: [], outline: true)
                .frame(height: 104)
                .padding(.leading, 8)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(WidgetStyle.ink)
                Text("Unlock this widget with Premium")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(WidgetStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Label("Premium", systemImage: "lock.fill")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(WidgetStyle.orange))
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
    }
}
