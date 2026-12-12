import SwiftUI

/// Pip uses the owner's artwork (Assets: PipSitting, PipFace, PipRun0-7).
/// Set to false to fall back to the older code-drawn Pip in PipArt.swift.
enum PipStyle {
    static let useArtwork = true
    static let runFrameCount = 8
    static let sittingAspect: CGFloat = 630.0 / 751.0
    static let faceAspect: CGFloat = 550.0 / 440.0
    static let runAspect: CGFloat = 543.0 / 399.0
}

/// Shows an artwork image in full color, or as a flat one-color silhouette.
struct PipArtworkImage: View {
    var name: String
    var palette: PipPalette
    var aspect: CGFloat

    var body: some View {
        Group {
            if palette.details {
                Image(name).resizable().interpolation(.high)
            } else {
                Image(name).renderingMode(.template).resizable().foregroundStyle(palette.body)
            }
        }
        .aspectRatio(aspect, contentMode: .fit)
    }
}

/// Pip sitting, blinking and wagging her tail.
struct PipSittingView: View {
    var palette: PipPalette = .color
    var animated = true

    var body: some View {
        if PipStyle.useArtwork {
            TimelineView(.animation(paused: !animated)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                // Gentle breathing so she never looks frozen.
                let breathe = 1 + 0.012 * sin(t * 2.2)
                PipArtworkImage(name: "PipSitting", palette: palette, aspect: PipStyle.sittingAspect)
                    .scaleEffect(x: 1, y: CGFloat(breathe), anchor: .bottom)
            }
        } else {
            codeDrawn
        }
    }

    private var codeDrawn: some View {
        TimelineView(.animation(paused: !animated)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                PipArt.fit(&ctx, size: size, board: PipArt.sittingBoard)
                PipArt.drawSitting(&ctx, p: palette, blink: PipArt.blink(t), wag: CGFloat(sin(t * 2.2)))
            }
        }
        .aspectRatio(PipArt.sittingBoard.width / PipArt.sittingBoard.height, contentMode: .fit)
    }
}

/// Just Pip's face, for small badges and the analyzing screen.
struct PipFaceView: View {
    var palette: PipPalette = .color

    var body: some View {
        if PipStyle.useArtwork {
            PipArtworkImage(name: "PipFace", palette: palette, aspect: PipStyle.faceAspect)
        } else {
            codeDrawn
        }
    }

    private var codeDrawn: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                PipArt.fit(&ctx, size: size, board: PipArt.headBoard)
                PipArt.drawHead(&ctx, p: palette, blink: PipArt.blink(t + 1.3))
            }
        }
        .aspectRatio(PipArt.headBoard.width / PipArt.headBoard.height, contentMode: .fit)
    }
}

/// Pip galloping in place. `speed` is strides per second.
struct PipRunnerView: View {
    var palette: PipPalette = .color
    var speed: Double = 2.6

    var body: some View {
        if PipStyle.useArtwork {
            // Looping frames cut from the owner's running video (about 16 fps at normal speed).
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let fps = 16 * speed / 2.6
                let frame = Int(t * fps) % PipStyle.runFrameCount
                PipArtworkImage(name: "PipRun\(frame)", palette: palette, aspect: PipStyle.runAspect)
            }
        } else {
            codeDrawn
        }
    }

    private var codeDrawn: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                PipArt.fit(&ctx, size: size, board: PipArt.runnerBoard)
                PipArt.drawRunner(&ctx, p: palette, phase: t * speed * 2 * .pi)
            }
        }
        .aspectRatio(PipArt.runnerBoard.width / PipArt.runnerBoard.height, contentMode: .fit)
    }
}

/// Terry standing still (top-down view), breathing a little.
struct TerryStandingView: View {
    var palette: PipPalette = .color

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathe = 1 + 0.012 * sin(t * 1.8)
            PipArtworkImage(name: "TerryTop", palette: palette, aspect: Friend.terry.sittingAspect)
                .scaleEffect(x: 1, y: CGFloat(breathe), anchor: .bottom)
        }
    }
}

/// Terry walking in place. His side-view art is cut into a shell, head, tail and four legs;
/// the legs swing in opposite pairs while the body bobs and rocks.
struct TerryWalkView: View {
    var palette: PipPalette = .color
    /// 1 is a relaxed walk (one full stride cycle takes about 1.35 s).
    var speed: Double = 1.4

    private static let artWidth: CGFloat = 810
    private static let artHeight: CGFloat = 474
    static let aspect: CGFloat = artWidth / artHeight

    var body: some View {
        Group {
            if palette.details {
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    rig(phase: t * speed / 1.35 * 2 * .pi)
                }
            } else {
                rig(phase: 0).foregroundStyle(palette.body)
            }
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
    }

    private func layerImage(_ name: String) -> some View {
        Group {
            if palette.details {
                Image(name).resizable().interpolation(.high)
            } else {
                Image(name).renderingMode(.template).resizable()
            }
        }
    }

    /// One piece of Terry, turned around its joint (`pivot`, in art pixels) and optionally lifted.
    private func part(_ name: String, pivot: CGPoint, angle: Double, lift: Double = 0,
                      k: CGFloat, size: CGSize) -> some View {
        layerImage(name)
            .frame(width: size.width, height: size.height)
            .rotationEffect(.degrees(-angle),
                            anchor: UnitPoint(x: pivot.x / Self.artWidth, y: pivot.y / Self.artHeight))
            .offset(y: -CGFloat(lift) * k)
    }

    private func rig(phase: Double) -> some View {
        GeometryReader { geo in
            let k = geo.size.width / Self.artWidth
            let s = sin(phase)
            let c = cos(phase)
            ZStack {
                part("TerryWalkBFar", pivot: CGPoint(x: 210, y: 348), angle: 11 * s,
                     lift: 14 * max(0, c), k: k, size: geo.size)
                part("TerryWalkFFar", pivot: CGPoint(x: 536, y: 260), angle: -22 * (1 + s),
                     k: k, size: geo.size)
                part("TerryWalkBNear", pivot: CGPoint(x: 139, y: 309), angle: -11 * s,
                     lift: 14 * max(0, -c), k: k, size: geo.size)
                part("TerryWalkFNear", pivot: CGPoint(x: 484, y: 279), angle: 11 * s,
                     lift: 14 * max(0, c), k: k, size: geo.size)
                part("TerryWalkTail", pivot: CGPoint(x: 101, y: 288), angle: 7 * sin(phase + 1),
                     k: k, size: geo.size)
                part("TerryWalkHead", pivot: CGPoint(x: 525, y: 253), angle: 2.2 * sin(2 * phase + 0.6),
                     k: k, size: geo.size)
                part("TerryWalkBody", pivot: .zero, angle: 0, k: k, size: geo.size)
            }
            .rotationEffect(.degrees(-1.0 * s),
                            anchor: UnitPoint(x: 352.5 / Self.artWidth, y: 436.5 / Self.artHeight))
            .offset(y: -7 * abs(s) * k)
        }
    }
}

/// One colored stripe inside Pip: an activity's share of the daily goal (1.0 = the whole goal).
struct FillSegment: Identifiable, Equatable {
    var id: String
    var color: Color
    var amount: Double
}

/// The home-screen hero: a grey Pip that fills from the bottom with flat colored stripes,
/// one per activity, like a stacked bar. Switches to the running pose while the user runs.
/// `revealColors` briefly shows Pip's real artwork instead of the stripes.
struct PipFillView: View {
    var segments: [FillSegment]
    var isRunning: Bool = false
    var revealColors: Bool = false
    /// Which character to show. Left empty, it follows the friend picked on the friends screen.
    var friend: Friend? = nil

    @AppStorage(Keys.selectedFriend) private var storedFriend = Friend.pip.rawValue
    private var activeFriend: Friend { friend ?? Friend(rawValue: storedFriend) ?? .pip }

    /// What is on screen. New stripes start at zero height and then grow, so every add animates.
    @State private var shown: [FillSegment] = []

    init(segments: [FillSegment], isRunning: Bool = false, revealColors: Bool = false, friend: Friend? = nil) {
        self.segments = segments
        self.isRunning = isRunning
        self.revealColors = revealColors
        self.friend = friend
    }

    /// Single-stripe convenience (onboarding).
    init(progress: Double, isRunning: Bool = false, color: Color = ActivityKind.walking.color) {
        self.init(segments: [FillSegment(id: "progress", color: color, amount: max(progress, 0))], isRunning: isRunning)
    }

    var body: some View {
        // While running (or when tapped) Pip shows her real artwork colors, no stripes.
        let showRealColors = revealColors || isRunning
        return ZStack {
            art(.silhouette(Theme.silhouette))
                .opacity(showRealColors ? 0 : 1)
            stripes
                .mask { art(.silhouette(.black)) }
                .opacity(showRealColors ? 0 : 1)
            art(.color)
                .opacity(showRealColors ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.18), value: isRunning)
        .animation(.easeInOut(duration: 0.3), value: revealColors)
        .onAppear { shown = segments }
        .onChange(of: segments) { _, new in
            // Stage new stripes at zero height, then animate everything to the new sizes.
            let old = shown
            shown = new.map { seg in
                if let previous = old.first(where: { $0.id == seg.id }) {
                    return FillSegment(id: seg.id, color: seg.color, amount: previous.amount)
                }
                return FillSegment(id: seg.id, color: seg.color, amount: 0)
            }
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.9)) { shown = new }
            }
        }
    }

    /// Stripes drawn top-first; each one fills from the bottom up to its own top edge,
    /// and the stripes below paint over it, which leaves a clean stack of bands.
    private var stripes: some View {
        let total = shown.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 1 ? 1 / total : 1          // past 100%: shrink to fit
        var tops: [Double] = []
        var running = 0.0
        for seg in shown {
            running += max(seg.amount, 0) * scale
            tops.append(running)
        }
        return ZStack {
            ForEach(Array(shown.enumerated().reversed()), id: \.element.id) { index, seg in
                WaveShape(level: mapped(tops[index]), phase: 0, amplitude: 0)
                    .fill(seg.color)
            }
        }
    }

    /// Pip's art doesn't touch the very top/bottom of its box, so map progress onto the visible body.
    private func mapped(_ p: Double) -> Double {
        if p <= 0.0005 { return 0 }
        if p >= 0.999 { return 1 }
        if activeFriend == .terry { return p }   // Terry's picture fills the whole box
        return PipStyle.useArtwork ? 0.03 + p * 0.94 : 0.06 + p * 0.86
    }

    @ViewBuilder
    private func art(_ palette: PipPalette) -> some View {
        if activeFriend == .terry {
            if isRunning {
                TerryWalkView(palette: palette)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(.opacity)
            } else {
                TerryStandingView(palette: palette)
                    .transition(.opacity)
            }
        } else if isRunning {
            PipRunnerView(palette: palette, speed: 2.8)
                .transition(.opacity)
        } else {
            PipSittingView(palette: palette)
                .transition(.opacity)
        }
    }
}

/// A rising fill with a sine-wave surface. `level` animates; `phase` scrolls the wave.
struct WaveShape: Shape {
    var level: Double
    var phase: Double
    var amplitude: CGFloat = 6

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let clamped = min(max(level, 0), 1)
        let y0 = rect.maxY - rect.height * CGFloat(clamped)
        let amp: CGFloat = (clamped <= 0.001 || clamped >= 0.999) ? 0 : amplitude
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: y0))
        let steps = 48
        for i in 0...steps {
            let f = CGFloat(i) / CGFloat(steps)
            let y = y0 + CGFloat(sin(Double(f) * .pi * 3 + phase)) * amp
            p.addLine(to: CGPoint(x: rect.minX + rect.width * f, y: y))
        }
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// Pip dashes across the screen (with dust puffs) every time `trigger` changes.
struct PipDashOverlay: View {
    var trigger: Int
    /// Vertical position of the run, as a fraction of the overlay's height.
    var yFraction: CGFloat = 0.55
    private let duration = 1.5
    @State private var start: Date?

    var body: some View {
        GeometryReader { geo in
            if let start {
                TimelineView(.animation) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(start)
                    let width = Double(geo.size.width) + 300
                    let y = geo.size.height * yFraction
                    ZStack {
                        ForEach(0..<6, id: \.self) { i in
                            let puffTime = elapsed - Double(i) * 0.07
                            let px = -150 + width * Self.ease(min(max(puffTime / duration, 0), 1)) - 70
                            let grow = CGFloat(i) * 5
                            Circle()
                                .fill(Theme.spot.opacity(0.16 * (1 - Double(i) / 6)))
                                .frame(width: 22 + grow, height: 22 + grow)
                                .position(x: CGFloat(px), y: y + 34 - grow / 3)
                        }
                        PipRunnerView(speed: 3.4)
                            .frame(width: 170)
                            .position(x: CGFloat(-150 + width * Self.ease(min(elapsed / duration, 1))), y: y)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            start = Date()
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.1) { start = nil }
        }
    }

    static func ease(_ x: Double) -> Double {
        x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2
    }
}

#Preview("Pip") {
    VStack(spacing: 24) {
        PipFillView(progress: 0.55).frame(height: 300)
        PipRunnerView().frame(height: 120)
    }
    .padding()
}
