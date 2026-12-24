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
        case 1: String(localized: "Sunday stroll?\nMore like Sunday glow!")
        case 2: String(localized: "Monday, meet\nyour match!")
        case 3: String(localized: "Tuesday tracks,\ntotally crushed!")
        case 4: String(localized: "Hump day?\nMore like jump day!")
        case 5: String(localized: "Thursday zoomies,\nofficially unlocked!")
        case 6: String(localized: "Fri-YAY!\nPaws down, goal done!")
        default: String(localized: "Spots out, paws up.\nSaturday is yours!")
        }
    }
}

/// The still card that gets shared. Designed at 360 x 640 points.
struct ShareCardView: View {
    var data: ShareCardData

    static let size = CGSize(width: 360, height: 640)
    static let shape = RoundedRectangle(cornerRadius: 34, style: .continuous)

    private var habitat: Habitat? { data.habitat }
    private var dark: Bool { data.habitat?.isDark ?? false }

    /// Gold on the plain card. On a habitat's colorful sky that can't be read, so there it's dark (or white at night).
    private var dateColor: Color {
        guard let habitat else { return Theme.goldDeep }
        return habitat.isDark ? .white.opacity(0.85) : Theme.ink.opacity(0.75)
    }

    /// The app's name at the bottom, readable on light and dark ground.
    private var footerColor: Color {
        guard let habitat else { return Theme.ink.opacity(0.55) }
        return habitat.hasDarkGround ? .white.opacity(0.95) : Theme.ink.opacity(0.75)
    }

    private struct TightLabelStyle: LabelStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(spacing: 3) { configuration.icon; configuration.title }
        }
    }

    var body: some View {
        ZStack {
            if let habitat {
                HabitatScene(habitat: habitat, animated: false, focusY: 0.64)
                habitatLayout
            } else {
                LinearGradient(colors: [Color(hex: 0xFFF4D9), Color(hex: 0xFFFDF8)],
                               startPoint: .top, endPoint: .center)
                plainLayout
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(Self.shape)
    }

    /// The finished card to share, 1080 x 1920 pixels with see-through corners.
    @MainActor static func picture(of data: ShareCardData) -> UIImage? {
        let renderer = ImageRenderer(content: ShareCardView(data: data))
        renderer.scale = 3
        return renderer.uiImage
    }

    private var heading: some View {
        VStack(spacing: 6) {
            Text(data.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                .font(.rounded(13, .heavy))
                .kerning(1.5)
                .foregroundStyle(dateColor)
            Text(ShareCardData.phrase(for: data.date))
                .font(.rounded(25, .black))
                .multilineTextAlignment(.center)
                .foregroundStyle(dark ? .white : Theme.ink)
                .lineSpacing(1)
                // Always the two lines it was written in: longer languages get slightly smaller letters.
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 24)
        }
        .padding(.top, 28)
    }

    private var footer: some View {
        Text("CHEETAH STEPS")
            .font(.rounded(11, .heavy))
            .kerning(1)
            .foregroundStyle(footerColor)
            // A soft glow keeps it readable where grass or flowers run behind the letters.
            .shadow(color: footerGlow, radius: 3)
            .shadow(color: footerGlow, radius: 2)
            .padding(.bottom, 18)
    }

    private var footerGlow: Color {
        guard let habitat else { return .clear }
        return habitat.hasDarkGround ? .black.opacity(0.5) : .white.opacity(0.6)
    }

    private var activityIcons: some View {
        HStack(spacing: 12) {
            ForEach(data.kinds) { kind in
                Image(systemName: kind.symbol)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.8))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(kind.color))
            }
        }
    }

    /// The original cream card: big cheering friend, stats, streak, then the activity icons.
    /// The texts get their full height first and the friend takes the rest, so no text is ever cut off.
    private var plainLayout: some View {
        VStack(spacing: 0) {
            heading
                .layoutPriority(1)

            ZStack(alignment: .bottom) {
                confetti
                Ellipse()
                    .fill(Theme.ink.opacity(0.08))
                    .frame(width: 150, height: 20)
                CheeringPipView(segments: data.segments, friend: data.friend)
                    .frame(maxHeight: 300)
                    .padding(.bottom, 8)
            }
            .frame(maxHeight: 318)
            .padding(.top, 4)
            .layoutPriority(-1)

            HStack(spacing: 12) {
                Image(data.friend.sittingAsset)
                    .resizable()
                    .interpolation(.high)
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

            if data.streak > 0 {
                Label("\(data.streak)-day streak", systemImage: "flame.fill")
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Color(hex: 0xC9661B))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color(hex: 0xFFE7C6)))
                    .padding(.top, 8)
            }

            Spacer(minLength: 12)
                .layoutPriority(-2)
            activityIcons
            footer.padding(.top, 14)
        }
    }

    /// With a habitat: the friend stands on the habitat's ground, and the stats sit in one slim row,
    /// so the scenery (mountains, moon, trees) shows around them.
    private var habitatLayout: some View {
        VStack(spacing: 0) {
            heading
            Spacer(minLength: 0)
            ZStack(alignment: .bottom) {
                // Soft light glow behind the character, so its colors stand out on any habitat.
                Ellipse()
                    .fill(RadialGradient(colors: [Color.white.opacity(0.75), Color.white.opacity(0.35), Color.white.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 150))
                    .frame(width: 290, height: 305)
                    .offset(y: 24)
                Ellipse()
                    .fill(Color.black.opacity(0.12))
                    .frame(width: 130, height: 16)
                CheeringPipView(segments: data.segments, friend: data.friend)
                    .frame(height: 265)
                    .stickerOutline(.white, width: 5)   // white sticker edge so it stands out on any habitat
                    .padding(.bottom, 6)
            }
            .padding(.bottom, 4)

            HStack(spacing: 10) {
                Image(data.friend.sittingAsset)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(height: 50)
                    .layoutPriority(1)   // next to long texts the letters get smaller, not the friend
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(data.percent)")
                            .font(.rounded(32, .black))
                        Text("%")
                            .font(.rounded(16, .black))
                    }
                    .foregroundStyle(Theme.ink)
                    Text("\(data.steps.formatted()) steps")
                        .font(.rounded(12, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.55))
                    if data.streak > 0 {
                        Label("\(data.streak)-day streak", systemImage: "flame.fill")
                            .font(.rounded(12, .heavy))
                            .foregroundStyle(Color(hex: 0xC9661B))
                            .labelStyle(TightLabelStyle())
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                smallActivityIcons
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
            .padding(.horizontal, 16)

            footer.padding(.top, 12)
        }
    }

    /// The day's activities next to the numbers: one row, or two short rows when there are four or
    /// five, because one long row squeezed the little friend down to a dot.
    private var smallActivityIcons: some View {
        let kinds = data.kinds
        let perRow = kinds.count > 3 ? (kinds.count + 1) / 2 : 3
        return VStack(spacing: 5) {
            HStack(spacing: 6) { ForEach(kinds.prefix(perRow)) { smallIcon($0) } }
            if kinds.count > perRow {
                HStack(spacing: 6) { ForEach(kinds.dropFirst(perRow)) { smallIcon($0) } }
            }
        }
    }

    private func smallIcon(_ kind: ActivityKind) -> some View {
        Image(systemName: kind.symbol)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Theme.ink.opacity(0.8))
            .frame(width: 34, height: 34)
            .background(Circle().fill(kind.color))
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

/// The card as a story for Instagram or Facebook: 9 by 16, the shape of the whole phone screen.
///
/// Both apps draw their own things over the top and the bottom of a story (your name, the reply box),
/// so the card is a little smaller here and its own scenery, softly blurred, fills the rest.
struct ShareStoryView: View {
    var data: ShareCardData

    var body: some View {
        ZStack {
            if let habitat = data.habitat {
                HabitatScene(habitat: habitat, animated: false, focusY: 0.64)
                    .scaleEffect(1.2)
                    .blur(radius: 12)
                Color.black.opacity(0.12)
            } else {
                LinearGradient(colors: [Theme.gold, Theme.savannaBottom], startPoint: .top, endPoint: .bottom)
            }
            // The shadow comes from a plain shape behind the card. On the card itself, every single
            // drawing in it would cast its own in the finished picture.
            ShareCardView.shape
                .inset(by: 1)
                .fill(Theme.shadow)
                .shadow(color: Theme.shadow.opacity(0.35), radius: 14, y: 8)
                .scaleEffect(0.8)
            ShareCardView(data: data)
                .scaleEffect(0.8)
        }
        .frame(width: ShareCardView.size.width, height: ShareCardView.size.height)
        .clipped()
    }

    /// The finished picture, 1080 x 1920 pixels.
    @MainActor static func picture(of data: ShareCardData) -> Data? {
        let renderer = ImageRenderer(content: ShareStoryView(data: data))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage?.pngData()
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
/// Tapping Share swaps the button for four tiles: Messages, Instagram, Facebook and More.
struct GoalCelebrationView: View {
    var data: ShareCardData
    /// true the first time the goal is hit today: the cheer plays before the card.
    var playCheer: Bool = false
    @Environment(\.dismiss) private var dismiss
    @State private var picture: UIImage?
    @State private var cheering = false
    @State private var showTiles = Demo.shot == "polishShare" || Demo.shot == "shareFree"
    @State private var showMessage = false
    @State private var showShareList = false
    /// Instagram or Facebook was tapped, but that app isn't on this iPhone.
    @State private var appIsMissing = false
    @State private var missingApp = ShareTarget.instagram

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

            if picture != nil {
                if showTiles {
                    ShareTilesPanel(onPick: share)
                        .transition(.scale(scale: 0.92, anchor: .bottom).combined(with: .opacity))
                } else {
                    Button {
                        Haptics.soft()
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.76)) { showTiles = true }
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PillButtonStyle(color: Theme.sprint))
                    .transition(.opacity)
                }
            }

            Button("Close") { dismiss() }
                .font(.rounded(17, .bold))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Theme.background.ignoresSafeArea())
        .task { picture = ShareCardView.picture(of: data) }
        .sheet(isPresented: $showMessage) {
            if let png = picture?.pngData() {
                MessageComposer(picture: png) { showMessage = false }
                    .ignoresSafeArea()
            }
        }
        .sheet(isPresented: $showShareList) {
            if let picture {
                CardShareSheet(picture: picture)
                    .presentationDetents([.medium, .large])
                    .ignoresSafeArea()
            }
        }
        .alert("\(missingApp.title) isn't on this iPhone", isPresented: $appIsMissing) {
            Button("Share another way") {
                // Apple's list can only open once this message has closed.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showShareList = true }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Install the app first, or pick another way to share.")
        }
    }

    /// A tile was tapped. Whatever can't be done on this iPhone falls back to Apple's share list.
    private func share(to target: ShareTarget) {
        switch target {
        case .messages:
            if MessageComposer.isAvailable { showMessage = true } else { showShareList = true }
        case .instagram, .facebook:
            Task {
                guard let story = ShareStoryView.picture(of: data) else {
                    showShareList = true
                    return
                }
                switch await StorySharing.share(story, to: target) {
                case .opened:
                    break
                case .notInstalled:
                    missingApp = target
                    appIsMissing = true
                case .notSetUp:
                    showShareList = true
                }
            }
        case .more:
            showShareList = true
        }
    }
}

/// Picture for the build robot ("-shot polishStory"): the finished pictures just as others get them, for
/// the plain card and for one with a habitat. On top the stories, below them the cards for Messages.
struct StoryShot: View {
    @State private var stories: [UIImage] = []
    @State private var cards: [UIImage] = []

    var body: some View {
        VStack(spacing: 8) {
            row(stories)
            row(cards)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.gray)
        .task {
            var plain = ShareCardData.sample
            plain.habitat = nil
            let days = [plain, ShareCardData.sample]
            stories = days.compactMap { ShareStoryView.picture(of: $0).flatMap(UIImage.init(data:)) }
            cards = days.compactMap { ShareCardView.picture(of: $0) }
        }
    }

    private func row(_ pictures: [UIImage]) -> some View {
        HStack(spacing: 8) {
            ForEach(pictures, id: \.self) { Image(uiImage: $0).resizable().scaledToFit() }
        }
    }
}

extension ShareCardData {
    /// A made-up good day, for previews and the build robot's pictures.
    static let sample = ShareCardData(
        date: .now,
        segments: [
            FillSegment(id: "a", color: ActivityKind.walking.color, amount: 0.52),
            FillSegment(id: "b", color: ActivityKind.running.color, amount: 0.32),
            FillSegment(id: "c", color: ActivityKind.cycling.color, amount: 0.22),
        ],
        kinds: [.walking, .running, .cycling],
        steps: 10_610, goal: 10_000, streak: 3, habitat: .beach)
}

#Preview {
    GoalCelebrationView(data: .sample)
}
