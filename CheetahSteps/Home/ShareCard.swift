import SwiftUI

/// Everything the goal share card shows.
struct ShareCardData {
    var date: Date
    var segments: [FillSegment]      // bar colors, bottom stripe first
    var kinds: [ActivityKind]        // activities done today
    var steps: Int
    var goal: Int
    var streak: Int = 0
    var friend: Friend = .pip
    /// The chosen habitat is the card's backdrop. nil = the plain cream card.
    var habitat: Habitat? = nil

    var percent: Int { Int((Double(steps) / Double(max(goal, 1)) * 100).rounded()) }

    /// A playful line for each day of the week.
    static func phrase(for date: Date) -> String {
        switch Calendar.current.component(.weekday, from: date) {
        case 1: "Sunday stroll?\nMore like Sunday glow!"
        case 2: "Monday, meet\nyour match!"
        case 3: "Tuesday tracks,\ntotally crushed!"
        case 4: "Hump day?\nMore like jump day!"
        case 5: "Thursday zoomies,\nofficially unlocked!"
        case 6: "Fri-YAY!\nPaws down, goal done!"
        default: "Spots out, paws up.\nSaturday is yours!"
        }
    }
}

/// The still card that gets shared. Designed at 360 x 640 points.
struct ShareCardView: View {
    var data: ShareCardData

    static let size = CGSize(width: 360, height: 640)

    private var habitat: Habitat? { data.habitat }
    private var dark: Bool { data.habitat?.isDark ?? false }

    var body: some View {
        VStack(spacing: 0) {
            Text(data.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                .font(.rounded(13, .heavy))
                .kerning(1.5)
                .foregroundStyle(dark ? Color.white.opacity(0.85) : Theme.goldDeep)
                .padding(.top, 28)

            Text(ShareCardData.phrase(for: data.date))
                .font(.rounded(25, .black))
                .multilineTextAlignment(.center)
                .foregroundStyle(dark ? .white : Theme.ink)
                .lineSpacing(1)
                .padding(.top, 6)
                .padding(.horizontal, 24)

            ZStack(alignment: .bottom) {
                confetti
                Ellipse()
                    .fill(Theme.ink.opacity(0.08))
                    .frame(width: 150, height: 20)
                CheeringPipView(segments: data.segments, friend: data.friend)
                    .frame(height: 300)
                    .padding(.bottom, 8)
            }
            .frame(height: 318)

            Spacer(minLength: 0)

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(data.friend.sittingAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 72)
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("\(data.percent)")
                                .font(.rounded(48, .black))
                            Text("%")
                                .font(.rounded(23, .black))
                        }
                        .foregroundStyle(Theme.ink)
                        Text("\(data.steps.formatted()) of \(data.goal.formatted()) steps")
                            .font(.rounded(14, .bold))
                            .foregroundStyle(Theme.ink.opacity(0.55))
                    }
                }
                .padding(.top, 0)

                if data.streak > 0 {
                    Label("\(data.streak)-day streak", systemImage: "flame.fill")
                        .font(.rounded(14, .heavy))
                        .foregroundStyle(Color(hex: 0xC9661B))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color(hex: 0xFFE7C6)))
                        .padding(.top, 8)
                }

                HStack(spacing: 12) {
                    ForEach(data.kinds) { kind in
                        Image(systemName: kind.symbol)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Theme.ink.opacity(0.8))
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(kind.color))
                    }
                }
                .padding(.top, 10)
            }
            .padding(.vertical, habitat == nil ? 0 : 14)
            .padding(.horizontal, habitat == nil ? 0 : 18)
            .background {
                if habitat != nil {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white.opacity(0.88))
                }
            }
            .padding(.horizontal, 22)

            Text("CHEETAH STEPS")
                .font(.rounded(11, .heavy))
                .kerning(1)
                .foregroundStyle(habitat == nil ? Theme.ink.opacity(0.3) : Color.white.opacity(0.9))
                .shadow(color: .black.opacity(habitat == nil ? 0 : 0.3), radius: 2, y: 1)
                .padding(.top, 14)
                .padding(.bottom, 18)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background {
            if let habitat {
                Image(habitat.asset)
                    .resizable()
                    .scaledToFill()
                    .frame(width: Self.size.width, height: Self.size.height)
                    .clipped()
            } else {
                LinearGradient(colors: [Color(hex: 0xFFF4D9), Color(hex: 0xFFFDF8)],
                               startPoint: .top, endPoint: .center)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
    }

    /// A few still confetti pieces behind Pip.
    private var confetti: some View {
        let colors = ActivityKind.allCases.map(\.color) + [Theme.sprint]
        let pieces: [(x: CGFloat, y: CGFloat, w: CGFloat, r: Double)] = [
            (-150, -280, 9, 20), (-95, -190, 7, 70), (-150, -120, 10, 130), (-110, -60, 8, 40),
            (-135, -10, 6, 160), (-70, -250, 6, 100), (-80, -110, 7, 15), (-125, -165, 5, 60),
            (150, -275, 9, 150), (100, -250, 7, 30), (145, -140, 10, 60), (115, -80, 8, 110),
            (135, -20, 6, 10), (75, -200, 6, 80), (95, -130, 7, 140), (125, -180, 5, 45),
        ]
        return ZStack {
            ForEach(Array(pieces.enumerated()), id: \.offset) { i, p in
                RoundedRectangle(cornerRadius: 2)
                    .fill(colors[i % colors.count].opacity(0.9))
                    .frame(width: p.w, height: p.w * 1.6)
                    .rotationEffect(.degrees(p.r))
                    .offset(x: p.x, y: p.y + 10)
            }
        }
    }
}

/// The cheering Pip filled with today's bar colors, with her outline, face and spots on top.
struct CheeringPipView: View {
    var segments: [FillSegment]
    var friend: Friend = .pip

    var body: some View {
        let total = segments.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 0 ? 1 / total : 1   // the stripes always fill her completely
        ZStack {
            GeometryReader { geo in
                VStack(spacing: 0) {
                    ForEach(segments.reversed()) { seg in
                        Rectangle()
                            .fill(seg.color)
                            .frame(height: geo.size.height * max(seg.amount, 0) * scale)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                .background(segments.last?.color ?? ActivityKind.walking.color)
            }
            .mask { Image(friend.cheerShapeAsset).resizable().scaledToFit() }
            Image(friend.cheerLinesAsset).resizable().scaledToFit()
        }
        .aspectRatio(friend.cheerAspect, contentMode: .fit)
    }
}

/// The cheer moment: Pip hops with joy while confetti falls. Plays once, the first time the goal is hit each day.
struct GoalCheerView: View {
    var segments: [FillSegment]
    var friend: Friend = .pip
    @State private var hop = false
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("Goal reached!")
                .font(.rounded(38, .black))
                .foregroundStyle(Theme.sprint)
                .scaleEffect(appeared ? 1 : 0.4)
                .opacity(appeared ? 1 : 0)
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(Theme.ink.opacity(0.08))
                    .frame(width: 170, height: 24)
                    .scaleEffect(hop ? 0.7 : 1)
                CheeringPipView(segments: segments, friend: friend)
                    .frame(height: 360)
                    .rotationEffect(.degrees(hop ? -5 : 2), anchor: .bottom)
                    .scaleEffect(x: hop ? 0.97 : 1.04, y: hop ? 1.04 : 0.95, anchor: .bottom)
                    .offset(y: hop ? -60 : 0)
                    .padding(.bottom, 12)
            }
            .scaleEffect(appeared ? 1 : 0.6)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                Theme.background
                ConfettiView()
            }
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appeared = true }
            withAnimation(.easeInOut(duration: 0.32).repeatForever(autoreverses: true).delay(0.3)) { hop = true }
        }
    }
}

/// Slides up when the daily goal is reached: the card, a Share button and a Close button.
struct GoalCelebrationView: View {
    var data: ShareCardData
    /// true the first time the goal is hit today: the cheer plays before the card.
    var playCheer: Bool = false
    @Environment(\.dismiss) private var dismiss
    @State private var rendered: Image?
    @State private var cheering = false

    var body: some View {
        ZStack {
            card
            if cheering {
                GoalCheerView(segments: data.segments, friend: data.friend)
                    .transition(.opacity)
            }
        }
        .onAppear {
            guard playCheer else { return }
            cheering = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeInOut(duration: 0.45)) { cheering = false }
            }
        }
    }

    private var card: some View {
        VStack(spacing: 18) {
            GeometryReader { geo in
                let s = min(geo.size.width / ShareCardView.size.width, geo.size.height / ShareCardView.size.height)
                ShareCardView(data: data)
                    .scaleEffect(s)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
            }

            if let rendered {
                ShareLink(item: rendered,
                          preview: SharePreview("My Cheetah Steps day", image: rendered)) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle(color: Theme.sprint))
            }

            Button("Close") { dismiss() }
                .font(.rounded(17, .bold))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Theme.background.ignoresSafeArea())
        .task { render() }
    }

    @MainActor private func render() {
        let renderer = ImageRenderer(content: ShareCardView(data: data))
        renderer.scale = 3
        if let ui = renderer.uiImage { rendered = Image(uiImage: ui) }
    }
}

#Preview {
    GoalCelebrationView(data: ShareCardData(
        date: .now,
        segments: [
            FillSegment(id: "a", color: ActivityKind.walking.color, amount: 0.52),
            FillSegment(id: "b", color: ActivityKind.running.color, amount: 0.32),
            FillSegment(id: "c", color: ActivityKind.cycling.color, amount: 0.22),
        ],
        kinds: [.walking, .running, .cycling],
        steps: 10_610, goal: 10_000, streak: 3))
}
