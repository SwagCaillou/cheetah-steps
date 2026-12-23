import SwiftUI

/// One stop on the paw print trail: a round badge with a few words next to it.
struct TrailStop {
    var symbol: String
    var color: Color
    /// The icon's color, a dark shade of the badge.
    var ink: Color
    var title: String
    var text: String
}

/// Pip runs along at the top, and the paw prints left behind wind down past three stops.
/// Laid out on a 375 x 505 board that stretches with the screen, so it fits small iPhones too.
struct PawTrail: View {
    /// Three stops, top to bottom: left, right, left.
    var stops: [TrailStop]
    var shown: Bool
    var animated: Bool

    private static let board = CGSize(width: 375, height: 505)
    private static let stopSpots = [CGPoint(x: 80, y: 186), CGPoint(x: 295, y: 304), CGPoint(x: 80, y: 422)]
    /// When each stop pops in, a moment after the trail reaches it.
    static let stopDelays = [0.75, 1.1, 1.45]
    /// The trail, from right behind Pip, past the three stops and off the screen at the bottom right.
    private static let route = [
        CGPoint(x: 126, y: 111), CGPoint(x: 90, y: 121), CGPoint(x: 78, y: 144), CGPoint(x: 80, y: 186),
        CGPoint(x: 92, y: 226), CGPoint(x: 130, y: 243), CGPoint(x: 252, y: 245), CGPoint(x: 290, y: 266),
        CGPoint(x: 295, y: 304), CGPoint(x: 284, y: 344), CGPoint(x: 240, y: 361), CGPoint(x: 116, y: 363),
        CGPoint(x: 84, y: 384), CGPoint(x: 80, y: 422), CGPoint(x: 86, y: 458), CGPoint(x: 116, y: 475),
        CGPoint(x: 210, y: 479), CGPoint(x: 330, y: 480), CGPoint(x: 410, y: 486)
    ]

    var body: some View {
        GeometryReader { geo in
            let sx = geo.size.width / Self.board.width
            let sy = geo.size.height / Self.board.height
            let spots = Self.stopSpots.map { CGPoint(x: $0.x * sx, y: $0.y * sy) }
            let pawScale = min(1, max(0.8, sy))   // a touch smaller on small iPhones, to stay clear of the words
            let paws = Self.pawPrints(along: Self.route.map { CGPoint(x: $0.x * sx, y: $0.y * sy) }, around: spots,
                                      stepOut: 6 * pawScale)
            ZStack {
                ForEach(paws) { paw in
                    IconView(.paw, size: 16 * pawScale)
                        .foregroundStyle(Color(red: 0.87, green: 0.73, blue: 0.55).opacity(1 - 0.5 * paw.distance))
                        .rotationEffect(paw.angle)
                        .scaleEffect(shown ? 1 : 0.3)
                        .opacity(shown ? 1 : 0)
                        .position(paw.point)
                        .animation(pop(after: 0.6 + 1.1 * paw.distance), value: shown)
                }
                ForEach(stops.indices, id: \.self) { i in
                    row(i, at: spots[i], width: geo.size.width)
                }
                pip(sx: sx, sy: sy)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func pop(after delay: Double) -> Animation? {
        animated ? Animation.spring(response: 0.4, dampingFraction: 0.6).delay(delay) : nil
    }

    // MARK: Pip

    /// Pip runs in from the left, then keeps running on the spot.
    private func pip(sx: CGFloat, sy: CGFloat) -> some View {
        let k = min(sx, sy, 1.12)
        let width = 150 * k
        let height = width / PipStyle.runAspect
        return ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Theme.shadow.opacity(0.22))
                .frame(width: 116 * k, height: 12 * k)
                .blur(radius: 5 * k)
                .offset(x: 4 * k, y: 5 * k)
            PipRunnerView(speed: 2.4)
                .frame(width: width, height: height)
        }
        .position(x: 191 * sx, y: 111 * sy - height / 2)
        .offset(x: shown ? 0 : -(191 * sx + width))
        .animation(animated ? Animation.easeOut(duration: 0.9).delay(0.3) : nil, value: shown)
        .accessibilityHidden(true)
    }

    // MARK: Stops

    private func row(_ i: Int, at spot: CGPoint, width: CGFloat) -> some View {
        let stop = stops[i]
        let badgeOnLeft = i.isMultiple(of: 2)
        let gap: CGFloat = 48   // from the badge's middle to the words
        let room = max(60, badgeOnLeft ? width - spot.x - gap - 22 : spot.x - gap - 20)
        let middle = badgeOnLeft ? spot.x + gap + room / 2 : spot.x - gap - room / 2
        return ZStack {
            badge(stop)
                .scaleEffect(shown ? 1 : 0.3)
                .opacity(shown ? 1 : 0)
                .position(spot)
            VStack(alignment: badgeOnLeft ? .leading : .trailing, spacing: 2) {
                Text(stop.title)
                    .font(.rounded(19, .black))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(stop.text)
                    .font(.rounded(13.5, .bold))
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(badgeOnLeft ? .leading : .trailing)
            .frame(width: room, alignment: badgeOnLeft ? .leading : .trailing)
            .opacity(shown ? 1 : 0)
            .offset(x: shown ? 0 : (badgeOnLeft ? 14 : -14))
            .position(x: middle, y: spot.y)
        }
        .animation(pop(after: Self.stopDelays[i]), value: shown)
        .accessibilityElement(children: .combine)
    }

    private func badge(_ stop: TrailStop) -> some View {
        Image(systemName: stop.symbol)
            .font(.system(size: 27, weight: .bold))
            .foregroundStyle(stop.ink)
            .frame(width: 68, height: 68)
            .background {
                Circle()
                    .fill(stop.color)
                    .overlay(alignment: .top) {
                        // A soft shine across the top, like a candy button.
                        Capsule()
                            .fill(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0)], startPoint: .top, endPoint: .bottom))
                            .frame(width: 48, height: 26)
                            .padding(.top, 4)
                    }
            }
            .padding(5)
            .background(Circle().fill(.white))
            .shadow(color: Theme.shadow.opacity(0.16), radius: 9, y: 7)
    }

    // MARK: Paw prints

    private struct PawPrint: Identifiable {
        var id: Int
        var point: CGPoint
        var angle: Angle
        /// 0 right behind Pip, 1 at the far end of the trail.
        var distance: Double
    }

    /// Paw prints every 24 points along a smooth curve through `route`, stepping `stepOut` to the left and
    /// right in turns, with the toes pointing toward Pip. None touch the badges.
    private static func pawPrints(along route: [CGPoint], around stops: [CGPoint], stepOut: CGFloat) -> [PawPrint] {
        var curve: [CGPoint] = []
        for i in 0..<(route.count - 1) {
            let before = route[max(0, i - 1)]
            let after = route[min(route.count - 1, i + 2)]
            for step in 0..<40 {
                curve.append(point(before, route[i], route[i + 1], after, at: CGFloat(step) / 40))
            }
        }
        curve.append(route[route.count - 1])

        var length: CGFloat = 0
        for i in 1..<curve.count { length += hypot(curve[i].x - curve[i - 1].x, curve[i].y - curve[i - 1].y) }

        var prints: [PawPrint] = []
        var sinceLast: CGFloat = 12
        var walked: CGFloat = 0
        var count = 0
        for i in 1..<curve.count {
            let dx = curve[i].x - curve[i - 1].x
            let dy = curve[i].y - curve[i - 1].y
            let stepLength = hypot(dx, dy)
            sinceLast += stepLength
            walked += stepLength
            guard sinceLast >= 24 else { continue }
            sinceLast = 0
            count += 1
            let side: CGFloat = count.isMultiple(of: 2) ? stepOut : -stepOut
            let heading = atan2(dy, dx)
            let spot = CGPoint(x: curve[i].x + cos(heading + .pi / 2) * side, y: curve[i].y + sin(heading + .pi / 2) * side)
            guard stops.allSatisfy({ hypot(spot.x - $0.x, spot.y - $0.y) > 51 }) else { continue }
            prints.append(PawPrint(id: count, point: spot, angle: .radians(Double(heading) - .pi / 2),
                                   distance: Double(walked / max(length, 1))))
        }
        return prints
    }

    /// A point on the smooth (Catmull-Rom) curve between `b` and `c`; `a` and `d` are the neighbours that shape the bend.
    private static func point(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint, at t: CGFloat) -> CGPoint {
        func along(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
            let line: CGFloat = (c - a) * t
            let bend1: CGFloat = 2 * a - 5 * b
            let bend2: CGFloat = 4 * c - d
            let twist1: CGFloat = 3 * b - a
            let twist2: CGFloat = d - 3 * c
            let square: CGFloat = (bend1 + bend2) * t * t
            let cube: CGFloat = (twist1 + twist2) * t * t * t
            return (2 * b + line + square + cube) / 2
        }
        return CGPoint(x: along(a.x, b.x, c.x, d.x), y: along(a.y, b.y, c.y, d.y))
    }
}
