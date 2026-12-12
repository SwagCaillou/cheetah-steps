import SwiftUI

/// Everything the goal share card shows.
struct ShareCardData {
    var date: Date
    var segments: [FillSegment]      // bar colors, bottom stripe first
    var kinds: [ActivityKind]        // activities done today
    var steps: Int
    var goal: Int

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

    var body: some View {
        VStack(spacing: 0) {
            Text(data.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                .font(.rounded(13, .heavy))
                .kerning(1.5)
                .foregroundStyle(Theme.goldDeep)
                .padding(.top, 34)

            Text(ShareCardData.phrase(for: data.date))
                .font(.rounded(25, .black))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink)
                .lineSpacing(1)
                .padding(.top, 6)
                .padding(.horizontal, 24)

            ZStack(alignment: .bottom) {
                confetti
                Ellipse()
                    .fill(Theme.ink.opacity(0.08))
                    .frame(width: 115, height: 18)
                cheeringPip
                    .frame(height: 230)
                    .padding(.bottom, 10)
            }
            .frame(height: 282)

            HStack(spacing: 12) {
                Image("PipSitting")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 78)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(data.percent)")
                            .font(.rounded(52, .black))
                        Text("%")
                            .font(.rounded(23, .black))
                    }
                    .foregroundStyle(Theme.ink)
                    Text("\(data.steps.formatted()) of \(data.goal.formatted()) steps")
                        .font(.rounded(14, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                }
            }
            .padding(.top, 4)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                ForEach(data.kinds) { kind in
                    Image(systemName: kind.symbol)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(kind.color))
                }
            }

            Text("CHEETAH STEPS")
                .font(.rounded(11, .heavy))
                .kerning(1)
                .foregroundStyle(Theme.ink.opacity(0.3))
                .padding(.top, 14)
                .padding(.bottom, 18)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(
            LinearGradient(colors: [Color(hex: 0xFFF4D9), Color(hex: 0xFFFDF8)],
                           startPoint: .top, endPoint: .center)
        )
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
    }

    /// The cheering Pip filled with today's bar colors, with her outline, face and spots on top.
    private var cheeringPip: some View {
        let total = data.segments.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 0 ? 1 / total : 1   // the stripes always fill her completely
        return ZStack {
            GeometryReader { geo in
                VStack(spacing: 0) {
                    ForEach(data.segments.reversed()) { seg in
                        Rectangle()
                            .fill(seg.color)
                            .frame(height: geo.size.height * max(seg.amount, 0) * scale)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                .background(data.segments.last?.color ?? ActivityKind.walking.color)
            }
            .mask { Image("PipCheerShape").resizable().scaledToFit() }
            Image("PipCheerLines").resizable().scaledToFit()
        }
        .aspectRatio(500.0 / 619.0, contentMode: .fit)
    }

    /// A few still confetti pieces behind Pip.
    private var confetti: some View {
        let colors = ActivityKind.allCases.map(\.color) + [Theme.sprint]
        let pieces: [(x: CGFloat, y: CGFloat, w: CGFloat, r: Double)] = [
            (-140, -230, 9, 20), (-95, -190, 7, 70), (-150, -120, 10, 130), (-110, -60, 8, 40),
            (-135, -10, 6, 160), (-70, -250, 6, 100), (-80, -110, 7, 15), (-125, -165, 5, 60),
            (140, -225, 9, 150), (100, -250, 7, 30), (145, -140, 10, 60), (115, -80, 8, 110),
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

/// Slides up when the daily goal is reached: the card, a Share button and a Close button.
struct GoalCelebrationView: View {
    var data: ShareCardData
    @Environment(\.dismiss) private var dismiss
    @State private var rendered: Image?

    var body: some View {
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
        steps: 10_610, goal: 10_000))
}
