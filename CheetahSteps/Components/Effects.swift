import SwiftUI

/// Continuous confetti rain, drawn in a Canvas.
struct ConfettiView: View {
    var count = 80
    var colors: [Color] = [Theme.sprint, Theme.gold, Theme.runGreen,
                           Color(red: 0.45, green: 0.55, blue: 0.98),
                           Color(red: 0.98, green: 0.45, blue: 0.62)]

    private struct Piece {
        var x: Double, offset: Double, speed: Double, sway: Double, spin: Double
        var w: CGFloat, h: CGFloat, color: Color, round: Bool
    }

    @State private var pieces: [Piece] = []
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            Canvas { ctx, size in
                let fadeIn = min(t / 0.4, 1)
                for p in pieces {
                    let span = Double(size.height) + 60
                    // Starts above the screen on first appearance, then loops.
                    let y = (p.offset * span * 0.5 + t * p.speed).truncatingRemainder(dividingBy: span) - 30
                    let x = p.x * Double(size.width) + sin(t * p.sway + p.offset * 6) * 16
                    var c = ctx
                    c.opacity = fadeIn
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(t * p.spin))
                    c.scaleBy(x: CGFloat(abs(cos(t * p.spin * 0.7))) * 0.7 + 0.3, y: 1)
                    let rect = CGRect(x: -p.w / 2, y: -p.h / 2, width: p.w, height: p.h)
                    c.fill(p.round ? Path(ellipseIn: rect) : Path(rect), with: .color(p.color))
                }
            }
        }
        .onAppear {
            start = Date()
            guard pieces.isEmpty else { return }
            pieces = (0..<count).map { _ in
                let round = Double.random(in: 0...1) < 0.3
                return Piece(x: .random(in: 0...1), offset: .random(in: -1...0.2),
                             speed: .random(in: 90...170), sway: .random(in: 1...3),
                             spin: .random(in: -4...4),
                             w: round ? 7 : .random(in: 5...8), h: round ? 7 : .random(in: 10...15),
                             color: colors.randomElement() ?? Theme.sprint, round: round)
            }
        }
    }
}

/// Spinning rings of pulsing dots around Pip's face ("analyzing your data").
struct DotRingView: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let base = Double(min(size.width, size.height)) / 2
                let rings: [(radius: Double, dots: Int, speed: Double)] = [(0.55, 14, 0.5), (0.76, 20, -0.35), (0.96, 26, 0.22)]
                let colors = [Theme.sprint, Theme.gold, Theme.spot, Theme.blush, Theme.runGreen]
                for (i, ring) in rings.enumerated() {
                    for k in 0..<ring.dots {
                        let a = Double(k) / Double(ring.dots) * 2 * .pi + t * ring.speed
                        let pulse = (sin(t * 3 + Double(k) * 0.6 + Double(i)) + 1) / 2
                        let r = 2.5 + 3.5 * pulse
                        let x = Double(center.x) + cos(a) * base * ring.radius
                        let y = Double(center.y) + sin(a) * base * ring.radius
                        let color = colors[(k + i * 2 + Int(t * 1.5)) % colors.count]
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                                 with: .color(color.opacity(0.35 + 0.65 * pulse)))
                    }
                }
            }
        }
    }
}

/// Soft paw prints drifting upward, used behind the goal calculator.
struct PawDriftBackground: View {
    var color: Color = .white.opacity(0.13)

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for i in 0..<9 {
                    let seed = Double(i) * 1.618
                    let speed = 14 + (seed * 7).truncatingRemainder(dividingBy: 10)
                    let span = Double(size.height) + 120
                    let y = span - (t * speed + seed * 200).truncatingRemainder(dividingBy: span) - 60
                    let x = (seed * 0.37).truncatingRemainder(dividingBy: 1) * Double(size.width)
                        + sin(t * 0.4 + seed) * 20
                    let s = CGFloat(34 + (seed * 13).truncatingRemainder(dividingBy: 30))
                    let path = PipArt.pawPrint(at: CGPoint(x: x, y: y), size: s, rotation: sin(t * 0.3 + seed) * 0.5)
                    ctx.fill(path, with: .color(color))
                }
            }
        }
    }
}

/// A little bounce-in for list rows and cards. `delay` staggers them.
struct PopIn: ViewModifier {
    var delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : 0.85)
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 16)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(delay)) { shown = true }
            }
    }
}

extension View {
    func popIn(delay: Double = 0) -> some View { modifier(PopIn(delay: delay)) }
}

extension View {
    /// A solid outline hugging the shape of the view (like a sticker edge), so a character
    /// stands out against busy habitat backgrounds.
    func stickerOutline(_ color: Color, width: CGFloat = 2) -> some View {
        let d = width * 0.7071
        return compositingGroup()
            .shadow(color: color, radius: 0, x: width, y: 0)
            .shadow(color: color, radius: 0, x: -width, y: 0)
            .shadow(color: color, radius: 0, x: 0, y: width)
            .shadow(color: color, radius: 0, x: 0, y: -width)
            .shadow(color: color, radius: 0, x: d, y: d)
            .shadow(color: color, radius: 0, x: -d, y: d)
            .shadow(color: color, radius: 0, x: d, y: -d)
            .shadow(color: color, radius: 0, x: -d, y: -d)
    }
}
