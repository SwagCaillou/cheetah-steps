import SwiftUI

/// "Your day with Pip": the sun comes up on the left, stands high at noon and makes way for the moon
/// on the right, while Pip runs along the grass below. Drawn on a 335 x 262 board and stretched to
/// fit, so it also works on small iPhones where there is less room for the picture.
struct DayScene: View {
    /// 1 = the morning sun is out, 2 = the noon sun too, 3 = and the moon and stars.
    var lit: Int
    /// How much of the sun's dotted path is drawn (0...1).
    var path: CGFloat
    /// Pip has run in from the left.
    var pipIn: Bool

    private static let board = CGSize(width: 335, height: 262)

    var body: some View {
        GeometryReader { geo in
            let sx = geo.size.width / Self.board.width
            let sy = geo.size.height / Self.board.height
            // Round things and Pip keep their shape when the picture is squeezed.
            let k = min(sx, sy * 1.15)
            ZStack {
                sky
                stars.opacity(lit >= 3 ? 1 : 0)
                SunPath()
                    .trim(from: 0, to: path)
                    .stroke(.white.opacity(0.95), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 9]))
                SunDisc(radius: 13 * k, color: Color(red: 1.0, green: 0.68, blue: 0.31), rays: Color(red: 1.0, green: 0.60, blue: 0.24))
                    .shines(lit >= 1)
                    .position(x: 48 * sx, y: 166 * sy)
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Color(red: 1.0, green: 0.96, blue: 0.81), Color(red: 1.0, green: 0.96, blue: 0.81).opacity(0)],
                                             center: .center, startRadius: 0, endRadius: 44 * k))
                        .frame(width: 88 * k, height: 88 * k)
                    SunDisc(radius: 15 * k, color: Color(red: 1.0, green: 0.78, blue: 0.29), rays: Color(red: 1.0, green: 0.73, blue: 0.22))
                }
                .shines(lit >= 2)
                .position(x: 167 * sx, y: 42 * sy)
                Crescent()
                    .fill(Color(red: 1.0, green: 0.95, blue: 0.79))
                    .frame(width: 28 * k, height: 28 * k)
                    .shines(lit >= 3)
                    .position(x: 291 * sx, y: 124 * sy)
                hills
                pawPrints(sx: sx, sy: sy, k: k)
                pip(sx: sx, sy: sy, k: k)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    // MARK: Sky

    private var sky: some View {
        ZStack {
            LinearGradient(stops: [.init(color: Color(red: 1.0, green: 0.84, blue: 0.61), location: 0),
                                   .init(color: Color(red: 0.79, green: 0.90, blue: 0.96), location: 0.36),
                                   .init(color: Color(red: 0.73, green: 0.85, blue: 0.95), location: 0.62),
                                   .init(color: Color(red: 0.56, green: 0.53, blue: 0.82), location: 1)],
                           startPoint: .leading, endPoint: .trailing)
            // Lighter toward the horizon.
            LinearGradient(stops: [.init(color: .white.opacity(0), location: 0.34), .init(color: .white.opacity(0.55), location: 0.76)],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                ctx.scaleBy(x: size.width / Self.board.width, y: size.height / Self.board.height)
                Self.drawCloud(&ctx, at: CGPoint(x: 83, y: 43), scale: 1, opacity: 0.75)
                Self.drawCloud(&ctx, at: CGPoint(x: 214, y: 80), scale: 0.78, opacity: 0.55)
            }
        }
    }

    private static func drawCloud(_ ctx: inout GraphicsContext, at origin: CGPoint, scale: CGFloat, opacity: Double) {
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: origin.x + x * scale, y: origin.y + y * scale, width: w * scale, height: h * scale)
        }
        let cloud = Path(roundedRect: rect(0, 14, 50, 17), cornerRadius: 8.5 * scale)
            .union(Path(ellipseIn: rect(7, 3, 24, 24)))
            .union(Path(ellipseIn: rect(24, 8, 19, 19)))
        ctx.fill(cloud, with: .color(.white.opacity(opacity)))
    }

    private var stars: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / Self.board.width, y: size.height / Self.board.height)
            let spots: [(CGFloat, CGFloat, CGFloat)] = [(280, 38, 1.6), (306, 62, 1.3), (318, 30, 1.7), (252, 22, 1.2), (322, 96, 1.4), (262, 88, 1.2)]
            for (x, y, r) in spots {
                ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                         with: .color(Color(red: 1.0, green: 0.97, blue: 0.85)))
            }
        }
    }

    // MARK: Ground

    /// Two grassy hills, warm in the morning light on the left and cool in the evening on the right.
    private var hills: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / Self.board.width, y: size.height / Self.board.height)
            func grass(_ colors: [Color]) -> GraphicsContext.Shading {
                .linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: Self.board.width, y: 0))
            }
            var back = Path()
            back.move(to: CGPoint(x: -4, y: 178))
            back.addQuadCurve(to: CGPoint(x: 92, y: 172), control: CGPoint(x: 40, y: 158))
            back.addQuadCurve(to: CGPoint(x: 204, y: 170), control: CGPoint(x: 150, y: 188))
            back.addQuadCurve(to: CGPoint(x: 339, y: 174), control: CGPoint(x: 262, y: 152))
            back.addLine(to: CGPoint(x: 339, y: 266))
            back.addLine(to: CGPoint(x: -4, y: 266))
            back.closeSubpath()
            ctx.fill(back, with: grass([Color(red: 0.79, green: 0.87, blue: 0.56), Color(red: 0.62, green: 0.83, blue: 0.57), Color(red: 0.50, green: 0.69, blue: 0.66)]))

            var front = Path()
            front.move(to: CGPoint(x: -4, y: 198))
            front.addQuadCurve(to: CGPoint(x: 168, y: 194), control: CGPoint(x: 80, y: 184))
            front.addQuadCurve(to: CGPoint(x: 339, y: 190), control: CGPoint(x: 256, y: 204))
            front.addLine(to: CGPoint(x: 339, y: 266))
            front.addLine(to: CGPoint(x: -4, y: 266))
            front.closeSubpath()
            ctx.fill(front, with: grass([Color(red: 0.66, green: 0.81, blue: 0.43), Color(red: 0.50, green: 0.76, blue: 0.48), Color(red: 0.37, green: 0.56, blue: 0.60)]))

            // Tiny far-off trees.
            let cool = Color(red: 0.30, green: 0.50, blue: 0.53)
            let trees: [(x: CGFloat, color: Color)] = [(22, Color(red: 0.55, green: 0.71, blue: 0.34)), (262, cool), (270, cool)]
            for (x, color) in trees {
                var tree = Path()
                tree.move(to: CGPoint(x: x, y: 193))
                tree.addLine(to: CGPoint(x: x + 3, y: 186))
                tree.addLine(to: CGPoint(x: x + 6, y: 193))
                tree.closeSubpath()
                ctx.fill(tree, with: .color(color.opacity(0.9)))
            }
        }
    }

    /// Paw prints left behind Pip, fading toward the start of the day.
    private func pawPrints(sx: CGFloat, sy: CGFloat, k: CGFloat) -> some View {
        let spots: [(x: CGFloat, y: CGFloat, strength: Double)] = [(30, 213, 0.28), (50, 206, 0.32), (70, 214, 0.36), (90, 206, 0.40)]
        return ForEach(spots.indices, id: \.self) { i in
            IconView(.paw, size: 14 * k)
                .foregroundStyle(Color(red: 0.42, green: 0.29, blue: 0.17).opacity(spots[i].strength))
                .rotationEffect(.degrees(78))
                .position(x: spots[i].x * sx, y: spots[i].y * sy)
                .opacity(pipIn ? 1 : 0)
                .animation(.easeOut(duration: 0.3).delay(0.2 + Double(i) * 0.14), value: pipIn)
        }
    }

    private func pip(sx: CGFloat, sy: CGFloat, k: CGFloat) -> some View {
        let width = 132 * k
        let height = width / PipStyle.runAspect
        return ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color(red: 0.12, green: 0.20, blue: 0.16).opacity(0.32))
                .frame(width: 98 * k, height: 11 * k)
                .blur(radius: 4 * k)
                .offset(x: 4 * k, y: 3 * k)
            PipRunnerView(speed: 2.4)
                .frame(width: width, height: height)
                .stickerOutline(.white, width: 1.5)
        }
        .position(x: 177 * sx, y: 228 * sy - height / 2)
        .offset(x: pipIn ? 0 : -(177 * sx + width))
    }
}

/// The sun's way across the sky, from the morning sun up to noon and down to the moon.
private struct SunPath: Shape {
    func path(in rect: CGRect) -> Path {
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width / 335, y: rect.minY + y * rect.height / 262)
        }
        var p = Path()
        p.move(to: at(48, 166))
        p.addCurve(to: at(167, 42), control1: at(62, 64), control2: at(128, 42))
        p.addCurve(to: at(288, 118), control1: at(206, 42), control2: at(262, 58))
        return p
    }
}

/// A round sun with ten short rays and a soft shine.
private struct SunDisc: View {
    var radius: CGFloat
    var color: Color
    var rays: Color

    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { i in
                Capsule()
                    .fill(rays)
                    .frame(width: radius * 0.21, height: radius * 0.34)
                    .offset(y: -radius * 1.43)
                    .rotationEffect(.degrees(Double(i) * 36))
            }
            Circle()
                .fill(color)
                .frame(width: radius * 2, height: radius * 2)
            Circle()
                .fill(.white.opacity(0.35))
                .frame(width: radius * 0.66, height: radius * 0.66)
                .offset(x: -radius * 0.26, y: -radius * 0.26)
        }
    }
}

/// A crescent moon: a circle with a second circle cut out of its upper right.
private struct Crescent: Shape {
    func path(in rect: CGRect) -> Path {
        let cut = rect.insetBy(dx: rect.width * 0.08, dy: rect.height * 0.08)
            .offsetBy(dx: rect.width * 0.32, dy: -rect.height * 0.16)
        return Path(ellipseIn: rect).subtracting(Path(ellipseIn: cut))
    }
}

private extension View {
    /// Pops into the sky with a little bounce once it's out.
    func shines(_ out: Bool) -> some View {
        scaleEffect(out ? 1 : 0.2).opacity(out ? 1 : 0)
    }
}
