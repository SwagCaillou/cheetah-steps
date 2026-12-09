import SwiftUI

/// Pip sitting, blinking and wagging her tail.
struct PipSittingView: View {
    var palette: PipPalette = .color
    var animated = true

    var body: some View {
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

/// The home-screen hero: a grey Pip that fills with color from the bottom, with a
/// gently sloshing wave on top. Switches to the running pose while the user runs.
struct PipFillView: View {
    var progress: Double
    var isRunning: Bool = false

    /// Pip's art doesn't touch the very top/bottom of its box, so map progress onto the visible body.
    private var level: Double {
        if progress <= 0 { return 0 }
        if progress >= 1 { return 1 }
        return 0.06 + progress * 0.86
    }

    var body: some View {
        ZStack {
            art(.silhouette(Theme.silhouette))
            art(.color)
                .mask {
                    TimelineView(.animation) { timeline in
                        WaveShape(level: level, phase: timeline.date.timeIntervalSinceReferenceDate * 2.4)
                            .animation(.spring(response: 1.1, dampingFraction: 0.8), value: level)
                    }
                }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: isRunning)
    }

    @ViewBuilder
    private func art(_ palette: PipPalette) -> some View {
        if isRunning {
            PipRunnerView(palette: palette, speed: 2.8)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
        } else {
            PipSittingView(palette: palette)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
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
