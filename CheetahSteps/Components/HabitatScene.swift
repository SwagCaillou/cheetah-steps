import SwiftUI

/// Maps the habitat drawings' own coordinates (x 0...300, y -130...522) onto a view of any size,
/// filling it like `scaledToFill`. `focusY` picks which part shows when the picture is taller than
/// the view: 0 = top, 0.5 = middle, 1 = bottom.
struct SceneMap {
    static let sceneWidth: Double = 300
    static let sceneHeight: Double = 652
    static let sceneTop: Double = -130

    let s: Double
    let ox: Double
    let oy: Double

    init(size: CGSize, focusY: Double = 0.5) {
        s = max(size.width / Self.sceneWidth, size.height / Self.sceneHeight)
        ox = (size.width - Self.sceneWidth * s) / 2
        oy = (size.height - Self.sceneHeight * s) * focusY
    }

    func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: ox + x * s, y: oy + (y - Self.sceneTop) * s)
    }

    /// A point of the drawing as a fraction of the whole picture (for rotation anchors).
    func unit(_ x: Double, _ y: Double) -> UnitPoint {
        UnitPoint(x: x / Self.sceneWidth, y: (y - Self.sceneTop) / Self.sceneHeight)
    }

    var imageSize: CGSize { CGSize(width: Self.sceneWidth * s, height: Self.sceneHeight * s) }
    var imageCenter: CGPoint { CGPoint(x: ox + Self.sceneWidth * s / 2, y: oy + Self.sceneHeight * s / 2) }
}

/// How a cut-out layer of a habitat moves.
enum SceneMotion {
    /// Rocks back and forth around a point (palm fronds, vines).
    case sway(x: Double, y: Double, degrees: Double, period: Double)
    /// Floats up and down (a boat).
    case bob(dy: Double, period: Double)
    /// Leans sideways, pinned at the bottom (grass in the wind).
    case shear(baseY: Double, amount: Double, period: Double)
    /// Wings open and close, drifting a little (a butterfly).
    case flutter(x: Double, y: Double, period: Double)
}

struct SceneLayer: Identifiable {
    let asset: String
    let motion: SceneMotion
    /// Where the cut-out sits on the full 1290 x 2803 picture, in pixels. The files are trimmed to
    /// just the piece itself so they take far less memory than full-screen see-through pictures.
    let crop: CGRect
    var id: String { asset }

    static let pictureWidth: Double = 1290

    init(asset: String, motion: SceneMotion) {
        self.asset = asset
        self.motion = motion
        self.crop = Self.crops[asset] ?? CGRect(x: 0, y: 0, width: 1290, height: 2803)
    }

    private static let crops: [String: CGRect] = [
        "HabitatBeachBoat": CGRect(x: 944, y: 1528, width: 133, height: 142),
        "HabitatBeachFronds": CGRect(x: 81, y: 1262, width: 835, height: 580),
        "HabitatJungleButterfly": CGRect(x: 585, y: 1290, width: 115, height: 82),
        "HabitatJungleVine1": CGRect(x: 101, y: 276, width: 151, height: 763),
        "HabitatJungleVine2": CGRect(x: 1064, y: 276, width: 151, height: 935),
        "HabitatJungleVine3": CGRect(x: 410, y: 284, width: 134, height: 411),
        "HabitatSavannaGrass": CGRect(x: 0, y: 2368, width: 1290, height: 435)
    ]
}

extension Habitat {
    /// Cut-out pieces drawn over the background picture, each with its own gentle motion.
    var layers: [SceneLayer] {
        switch self {
        case .pond:
            []
        case .savanna:
            [SceneLayer(asset: "HabitatSavannaGrass", motion: .shear(baseY: 530, amount: 0.07, period: 3.6))]
        case .beach:
            [SceneLayer(asset: "HabitatBeachBoat", motion: .bob(dy: 1.4, period: 3.2)),
             SceneLayer(asset: "HabitatBeachFronds", motion: .sway(x: 116, y: 236, degrees: 2.6, period: 4.2))]
        case .jungle:
            [SceneLayer(asset: "HabitatJungleVine1", motion: .sway(x: 40, y: -64, degrees: 2.2, period: 5.0)),
             SceneLayer(asset: "HabitatJungleVine2", motion: .sway(x: 268, y: -64, degrees: 1.8, period: 6.2)),
             SceneLayer(asset: "HabitatJungleVine3", motion: .sway(x: 110, y: -62, degrees: 3.0, period: 4.4)),
             SceneLayer(asset: "HabitatJungleButterfly", motion: .flutter(x: 150, y: 180, period: 0.45))]
        case .snow, .night:
            []
        }
    }
}

/// A habitat with its little moving details: ripples, birds, swaying leaves, snow, twinkling stars.
/// `animated: false` draws one still moment (used for the share card and the small cards).
/// `small: true` uses a lighter copy of the background picture, for the little cards.
struct HabitatScene: View {
    var habitat: Habitat
    var animated: Bool = true
    var focusY: Double = 0.5
    var small: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let map = SceneMap(size: geo.size, focusY: focusY)
            if animated && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                    frame(map: map, t: timeline.date.timeIntervalSinceReferenceDate)
                }
            } else {
                frame(map: map, t: 3.3)
            }
        }
        .clipped()
    }

    private func frame(map: SceneMap, t: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Image(small ? habitat.asset + "Thumb" : habitat.asset)
                .resizable()
                .frame(width: map.imageSize.width, height: map.imageSize.height)
                .position(map.imageCenter)
            ForEach(habitat.layers) { layer in
                layerView(layer, map: map, t: t)
                    .position(map.imageCenter)
            }
            Canvas { ctx, _ in
                HabitatEffects.draw(habitat, in: &ctx, map: map, t: t)
            }
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func layerView(_ layer: SceneLayer, map: SceneMap, t: Double) -> some View {
        // A full-size see-through frame with the trimmed piece put back in its place, so the
        // motions below turn and lean around the same points as before.
        let k = map.imageSize.width / SceneLayer.pictureWidth
        let image = Color.clear
            .frame(width: map.imageSize.width, height: map.imageSize.height)
            .overlay(alignment: .topLeading) {
                Image(layer.asset)
                    .resizable()
                    .frame(width: layer.crop.width * k, height: layer.crop.height * k)
                    .offset(x: layer.crop.minX * k, y: layer.crop.minY * k)
            }
        switch layer.motion {
        case let .sway(x, y, degrees, period):
            image.rotationEffect(.degrees(degrees * sin(t * 2 * .pi / period)), anchor: map.unit(x, y))
        case let .bob(dy, period):
            image.offset(y: dy * map.s * sin(t * 2 * .pi / period))
        case let .shear(baseY, amount, period):
            let k = amount * sin(t * 2 * .pi / period)
            let pin = (baseY - SceneMap.sceneTop) * map.s
            image.transformEffect(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: -k * pin, ty: 0))
        case let .flutter(x, y, period):
            image
                .scaleEffect(x: 0.45 + 0.55 * abs(cos(t * .pi / period)), y: 1, anchor: map.unit(x, y))
                .offset(x: 8 * map.s * sin(t * 0.35), y: 5 * map.s * sin(t * 0.6))
        }
    }
}

/// The habitat filling the whole screen behind everything else, gently moving.
struct HabitatBackdrop: View {
    var habitat: Habitat
    var animated: Bool = true

    var body: some View {
        HabitatScene(habitat: habitat, animated: animated)
            .ignoresSafeArea()
    }
}

// MARK: - Drawn effects

enum HabitatEffects {
    static func draw(_ habitat: Habitat, in ctx: inout GraphicsContext, map: SceneMap, t: Double) {
        switch habitat {
        case .pond: ripples(&ctx, map, t)
        case .savanna: birds(&ctx, map, t)
        case .beach: glints(&ctx, map, t)
        case .jungle: break
        case .snow: snowfall(&ctx, map, t)
        case .night: night(&ctx, map, t)
        }
    }

    /// A repeatable "random" number from 0 to 1.
    private static func rand(_ i: Double) -> Double {
        let v = sin(i * 12.9898 + 78.233) * 43758.5453
        return v - floor(v)
    }

    // Pond: every few seconds a ring spreads out on the water and fades.
    private static func ripples(_ ctx: inout GraphicsContext, _ m: SceneMap, _ t: Double) {
        let spots: [(Double, Double, Double)] = [(92, 356, 0), (206, 350, 2.1), (150, 374, 4.3)]
        let cycle = 6.5, life = 2.6
        for (x, y, delay) in spots {
            let phase = (t + delay).truncatingRemainder(dividingBy: cycle)
            guard phase < life else { continue }
            for ring in 0..<2 {
                let p = phase / life - Double(ring) * 0.25
                guard p > 0 else { continue }
                let rx = (3 + 20 * p) * m.s, ry = rx * 0.32
                let c = m.point(x, y)
                let rect = CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.6 * (1 - p))),
                           lineWidth: 1.3 * m.s)
            }
        }
    }

    // Savanna: a few birds glide across the sky, flapping.
    private static func birds(_ ctx: inout GraphicsContext, _ m: SceneMap, _ t: Double) {
        let birds: [(y: Double, speed: Double, offset: Double, size: Double)] =
            [(70, 6, 0, 1), (88, 6, 22, 0.8), (40, 4.5, 170, 0.9)]
        let color = Color(red: 0.55, green: 0.3, blue: 0.18).opacity(0.75)
        for (i, b) in birds.enumerated() {
            let x = -20 + (t * b.speed + b.offset).truncatingRemainder(dividingBy: 360)
            let y = b.y + 4 * sin(t * 0.8 + Double(i))
            let f = sin(t * 6 + Double(i) * 1.7)
            let w = 7 * b.size
            var path = Path()
            path.move(to: m.point(x - w, y - 2.5 * f))
            path.addQuadCurve(to: m.point(x, y), control: m.point(x - w / 2, y - 3.5 * f - 1))
            path.addQuadCurve(to: m.point(x + w, y - 2.5 * f), control: m.point(x + w / 2, y - 3.5 * f - 1))
            ctx.stroke(path, with: .color(color),
                       style: StrokeStyle(lineWidth: 1.7 * m.s, lineCap: .round, lineJoin: .round))
        }
    }

    // Beach: little sparkles flash on the sea now and then.
    private static func glints(_ ctx: inout GraphicsContext, _ m: SceneMap, _ t: Double) {
        let spots: [(Double, Double)] = [(140, 262), (60, 276), (210, 292), (260, 270), (120, 300), (180, 318), (30, 312)]
        for (i, (x, y)) in spots.enumerated() {
            let pulse = pow(max(0, sin(t * 0.9 + Double(i) * 2.3)), 12)
            guard pulse > 0.02 else { continue }
            sparkle(&ctx, center: m.point(x, y), size: 4 * m.s * (0.6 + 0.4 * pulse), color: .white.opacity(pulse))
        }
    }

    // Snowy mountain: light snow drifting down.
    private static func snowfall(_ ctx: inout GraphicsContext, _ m: SceneMap, _ t: Double) {
        for i in 0..<42 {
            let n = Double(i)
            let speed = 9 + rand(n + 1) * 12
            let r = 0.9 + rand(n + 2) * 1.6
            let y = -140 + (t * speed + rand(n + 3) * 670).truncatingRemainder(dividingBy: 670)
            let x = rand(n + 4) * 300 + 8 * sin(t * 0.6 + n)
            let c = m.point(x, y)
            let rr = r * m.s
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                     with: .color(.white.opacity(0.9)))
        }
    }

    // Night sky: twinkling stars, sparkles, an occasional shooting star and glowing fireflies.
    private static let stars: [(Double, Double, Double)] = [
        (24, -110, 1.3), (70, -96, 1.0), (130, -118, 1.5), (182, -90, 1.0), (250, -112, 1.3), (290, -80, 1.0),
        (40, -50, 1.0), (100, -60, 1.4), (160, -40, 1.0), (214, -58, 1.2), (276, -30, 1.4), (18, 10, 1.2),
        (76, 30, 1.0), (140, 4, 1.3), (270, 60, 1.0), (50, 110, 1.3), (120, 140, 1.0), (170, 100, 1.2),
        (288, 130, 1.2), (22, 170, 1.0), (210, 170, 1.0), (90, 200, 1.1), (250, 210, 1.0),
    ]
    private static let sparkles: [(Double, Double, Double)] = [(62, -20, 8), (151.5, 60, 6), (261.5, -70, 6), (31.2, 130, 5)]
    private static let fireflies: [(Double, Double, Double)] = [
        (80, 440, 9), (130, 470, 7), (200, 432, 9), (244, 480, 7), (160, 500, 6), (40, 490, 7), (280, 440, 6), (110, 390, 6),
    ]

    private static func night(_ ctx: inout GraphicsContext, _ m: SceneMap, _ t: Double) {
        for (i, (x, y, r)) in stars.enumerated() {
            let n = Double(i)
            let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (1.2 + rand(n) * 1.8) + n * 2.1))
            let rr = r * m.s
            let c = m.point(x, y)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                     with: .color(.white.opacity(twinkle)))
        }
        for (i, (x, y, size)) in sparkles.enumerated() {
            let pulse = 0.5 + 0.5 * sin(t * 1.4 + Double(i) * 1.9)
            sparkle(&ctx, center: m.point(x, y), size: size * m.s * (0.65 + 0.35 * pulse),
                    color: Color(red: 1, green: 0.97, blue: 0.85).opacity(0.55 + 0.45 * pulse))
        }

        // Shooting star: a quick streak every 9 seconds.
        let phase = t.truncatingRemainder(dividingBy: 9)
        if phase < 0.9 {
            let p = phase / 0.9
            let head = (x: 50 + 110 * p, y: -64 - 44 * p)
            let tail = (x: head.x - 34, y: head.y + 13.6)
            var path = Path()
            path.move(to: m.point(tail.x, tail.y))
            path.addLine(to: m.point(head.x, head.y))
            let fade = sin(p * .pi)
            ctx.stroke(path, with: .linearGradient(
                Gradient(colors: [.white.opacity(0), .white.opacity(fade)]),
                startPoint: m.point(tail.x, tail.y), endPoint: m.point(head.x, head.y)),
                style: StrokeStyle(lineWidth: 1.8 * m.s, lineCap: .round))
        }

        for (i, (x, y, r)) in fireflies.enumerated() {
            let n = Double(i)
            let c = m.point(x + 6 * sin(t * 0.5 + n), y + 4 * cos(t * 0.6 + n * 1.3))
            let glow = 0.55 + 0.45 * sin(t * 2.2 + n * 1.7)
            let rr = r * m.s * (0.8 + 0.3 * glow)
            let yellow = Color(red: 1, green: 0.9, blue: 0.36)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.97, blue: 0.66).opacity(glow),
                                                             yellow.opacity(0.8 * glow), yellow.opacity(0)]),
                                           center: c, startRadius: 0, endRadius: rr))
        }
    }

    /// A four-pointed twinkle.
    private static func sparkle(_ ctx: inout GraphicsContext, center c: CGPoint, size: Double, color: Color) {
        let w = size * 0.25
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - size))
        p.addLine(to: CGPoint(x: c.x + w, y: c.y - w))
        p.addLine(to: CGPoint(x: c.x + size, y: c.y))
        p.addLine(to: CGPoint(x: c.x + w, y: c.y + w))
        p.addLine(to: CGPoint(x: c.x, y: c.y + size))
        p.addLine(to: CGPoint(x: c.x - w, y: c.y + w))
        p.addLine(to: CGPoint(x: c.x - size, y: c.y))
        p.addLine(to: CGPoint(x: c.x - w, y: c.y - w))
        p.closeSubpath()
        ctx.fill(p, with: .color(color))
    }
}
