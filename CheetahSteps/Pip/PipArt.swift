import SwiftUI

/// Colors used to paint Pip. A "silhouette" palette paints every part one flat color,
/// which is how the empty (grey) Pip and the fill mask are drawn.
struct PipPalette {
    var body: Color
    var farLeg: Color
    var belly: Color
    var outline: Color
    var spot: Color
    var ear: Color
    var blush: Color
    var details: Bool

    static let color = PipPalette(body: Theme.gold, farLeg: Theme.goldDeep, belly: Theme.cream,
                                  outline: Theme.outline, spot: Theme.spot, ear: Theme.earBrown,
                                  blush: Theme.blush, details: true)

    static func silhouette(_ c: Color) -> PipPalette {
        PipPalette(body: c, farLeg: c, belly: c, outline: c, spot: c, ear: c, blush: c, details: false)
    }
}

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

/// All of Pip is drawn with paths in a fixed art-board and scaled to fit, so every
/// pose can be animated frame by frame (blinks, tail wag, galloping legs).
enum PipArt {
    static let sittingBoard = CGRect(x: 0, y: 0, width: 200, height: 240)
    static let headBoard = CGRect(x: 30, y: 8, width: 140, height: 126)
    static let runnerBoard = CGRect(x: 0, y: 0, width: 220, height: 130)

    static func fit(_ ctx: inout GraphicsContext, size: CGSize, board: CGRect) {
        let s = min(size.width / board.width, size.height / board.height)
        ctx.translateBy(x: (size.width - board.width * s) / 2, y: (size.height - board.height * s) / 2)
        ctx.scaleBy(x: s, y: s)
        ctx.translateBy(x: -board.minX, y: -board.minY)
    }

    /// 1 = eyes open, 0 = closed. Blinks every ~4 seconds.
    static func blink(_ t: Double) -> CGFloat {
        let c = t.truncatingRemainder(dividingBy: 4.2)
        guard c < 0.16 else { return 1 }
        return CGFloat(abs(c - 0.08) / 0.08)
    }

    // MARK: - Shape helpers

    static func blob(_ c: inout GraphicsContext, _ path: Path, _ fill: Color, _ outline: Color, _ lw: CGFloat = 6) {
        c.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
        c.fill(path, with: .color(fill))
    }

    static func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
    }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        oval(cx - r, cy - r, r * 2, r * 2)
    }

    static func pill(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: min(w, h) / 2)
    }

    // MARK: - Sitting Pip (front-facing, like the reference art)

    static func drawSitting(_ c: inout GraphicsContext, p: PipPalette, blink: CGFloat, wag: CGFloat) {
        let o = p.outline
        if p.details { c.fill(oval(36, 222, 136, 16), with: .color(.black.opacity(0.07))) }

        // Tail curling up on the left
        var tail = Path()
        tail.move(to: pt(66, 212))
        tail.addCurve(to: pt(26 + wag * 7, 132 - abs(wag) * 3),
                      control1: pt(30, 212),
                      control2: pt(16 + wag * 4, 170))
        c.stroke(tail, with: .color(o), style: StrokeStyle(lineWidth: 24, lineCap: .round))
        c.stroke(tail, with: .color(p.body), style: StrokeStyle(lineWidth: 15, lineCap: .round))
        if p.details {
            c.stroke(tail.trimmedPath(from: 0.52, to: 0.61), with: .color(p.spot), style: StrokeStyle(lineWidth: 15))
            c.stroke(tail.trimmedPath(from: 0.72, to: 0.80), with: .color(p.spot), style: StrokeStyle(lineWidth: 15))
            c.stroke(tail.trimmedPath(from: 0.90, to: 1.0), with: .color(p.ear), style: StrokeStyle(lineWidth: 15, lineCap: .round))
        }

        // Back haunches and paws
        blob(&c, oval(44, 166, 48, 58), p.body, o)
        blob(&c, oval(108, 166, 48, 58), p.body, o)
        if p.details {
            for s in [(48.0, 182.0, 7.0, 9.0), (51, 199, 6, 7), (145, 182, 7, 9), (143, 199, 6, 7)] {
                c.fill(oval(s.0, s.1, s.2, s.3), with: .color(p.spot))
            }
        }
        blob(&c, oval(38, 206, 38, 22), p.belly, o)
        blob(&c, oval(124, 206, 38, 22), p.belly, o)

        // Body and chest fluff
        blob(&c, Path(roundedRect: CGRect(x: 60, y: 116, width: 80, height: 110), cornerRadius: 38), p.body, o)
        if p.details {
            c.fill(oval(74, 118, 52, 66), with: .color(p.belly))
            for s in [(63.0, 140.0, 7.0, 9.0), (130, 140, 7, 9), (64, 158, 6, 8), (131, 158, 6, 8)] {
                c.fill(oval(s.0, s.1, s.2, s.3), with: .color(p.spot))
            }
        }

        // Front legs
        blob(&c, pill(72, 168, 26, 58), p.body, o)
        blob(&c, pill(102, 168, 26, 58), p.body, o)
        if p.details {
            c.fill(oval(80, 184, 6, 8), with: .color(p.spot))
            c.fill(oval(113, 190, 6, 8), with: .color(p.spot))
            c.fill(oval(84, 198, 5, 6), with: .color(p.spot))
        }
        blob(&c, oval(68, 210, 34, 20), p.belly, o)
        blob(&c, oval(98, 210, 34, 20), p.belly, o)
        if p.details {
            var toes = Path()
            for x in [80.0, 89, 110, 119] {
                toes.move(to: pt(x, 219))
                toes.addLine(to: pt(x, 226))
            }
            c.stroke(toes, with: .color(o), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }

        drawHead(&c, p: p, blink: blink)
    }

    static func drawHead(_ c: inout GraphicsContext, p: PipPalette, blink: CGFloat) {
        let o = p.outline
        // Ears
        blob(&c, circle(58, 42, 22), p.ear, o)
        blob(&c, circle(142, 42, 22), p.ear, o)
        if p.details {
            c.fill(circle(62, 46, 12), with: .color(p.belly))
            c.fill(circle(138, 46, 12), with: .color(p.belly))
        }
        // Fluffy tuft
        var tuft = Path()
        tuft.move(to: pt(86, 34))
        tuft.addLine(to: pt(93, 14))
        tuft.addLine(to: pt(100, 27))
        tuft.addLine(to: pt(108, 11))
        tuft.addLine(to: pt(114, 34))
        tuft.closeSubpath()
        blob(&c, tuft, p.body, o, 5)
        // Head
        blob(&c, oval(36, 22, 128, 106), p.body, o)
        guard p.details else { return }

        // Muzzle
        c.fill(oval(62, 66, 76, 56), with: .color(p.belly))
        // Head spots
        for s in [(76.0, 36.0, 9.0, 12.0), (95, 33, 8, 10), (114, 36, 9, 12), (131, 52, 7, 10),
                  (61, 54, 7, 10), (104, 48, 6, 8), (86, 49, 6, 8)] {
            c.fill(oval(s.0, s.1, s.2, s.3), with: .color(p.spot))
        }
        // Eyes
        let eh = max(1.6, 15 * blink)
        c.fill(oval(73, 84 - eh / 2, 14, eh), with: .color(o))
        c.fill(oval(113, 84 - eh / 2, 14, eh), with: .color(o))
        if blink > 0.6 {
            c.fill(circle(77.5, 80, 2.6), with: .color(.white))
            c.fill(circle(117.5, 80, 2.6), with: .color(.white))
        }
        // Blush
        c.fill(oval(52, 92, 24, 14), with: .color(p.blush.opacity(0.75)))
        c.fill(oval(124, 92, 24, 14), with: .color(p.blush.opacity(0.75)))
        // Nose
        var nose = Path()
        nose.move(to: pt(93, 90))
        nose.addQuadCurve(to: pt(107, 90), control: pt(100, 86))
        nose.addQuadCurve(to: pt(93, 90), control: pt(100, 100))
        c.fill(nose, with: .color(o))
        // Smile
        var mouth = Path()
        mouth.move(to: pt(100, 95))
        mouth.addLine(to: pt(100, 99))
        mouth.addQuadCurve(to: pt(92, 100), control: pt(95, 104))
        mouth.move(to: pt(100, 99))
        mouth.addQuadCurve(to: pt(108, 100), control: pt(105, 104))
        c.stroke(mouth, with: .color(o), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
    }

    // MARK: - Running Pip (side view, facing right)

    /// `phase` advances 2π per stride.
    static func drawRunner(_ c: inout GraphicsContext, p: PipPalette, phase: Double) {
        let o = p.outline
        let bob = CGFloat(sin(phase * 2)) * 3
        let stretch = CGFloat(sin(phase)) * 5

        if p.details { c.fill(oval(48, 118, 132, 10), with: .color(.black.opacity(0.06))) }

        // Tail streaming behind
        var tail = Path()
        tail.move(to: pt(66, 60 + bob))
        tail.addCurve(to: pt(10, 44 + CGFloat(sin(phase * 2 + 1)) * 10 + bob),
                      control1: pt(44, 70 + bob),
                      control2: pt(28, 38 + bob))
        c.stroke(tail, with: .color(o), style: StrokeStyle(lineWidth: 17, lineCap: .round))
        c.stroke(tail, with: .color(p.body), style: StrokeStyle(lineWidth: 10, lineCap: .round))
        if p.details {
            c.stroke(tail.trimmedPath(from: 0.45, to: 0.55), with: .color(p.spot), style: StrokeStyle(lineWidth: 10))
            c.stroke(tail.trimmedPath(from: 0.86, to: 1.0), with: .color(p.ear), style: StrokeStyle(lineWidth: 10, lineCap: .round))
        }

        let backHip = pt(80, 78 + bob)
        let frontHip = pt(146, 78 + bob)
        let swing = 0.95

        // Far legs (drawn first, slightly darker)
        leg(&c, hip: pt(backHip.x + 8, backHip.y), angle: sin(phase + 0.55) * swing, front: false, fill: p.farLeg, p: p)
        leg(&c, hip: pt(frontHip.x - 8, frontHip.y), angle: sin(phase + .pi + 0.55) * swing, front: true, fill: p.farLeg, p: p)

        // Body
        blob(&c, oval(56 - stretch / 2, 42 + bob, 116 + stretch, 50), p.body, o)
        if p.details {
            c.fill(oval(76, 72 + bob, 76, 16), with: .color(p.belly))
            let bodySpots: [(CGFloat, CGFloat)] = [(70, 52), (88, 48), (106, 54), (124, 48), (94, 63), (116, 64), (77, 65), (138, 58), (150, 50)]
            for s in bodySpots {
                c.fill(oval(s.0, s.1 + bob, 7, 8), with: .color(p.spot))
            }
        }

        // Near legs
        leg(&c, hip: backHip, angle: sin(phase) * swing, front: false, fill: p.body, p: p)
        leg(&c, hip: frontHip, angle: sin(phase + .pi) * swing, front: true, fill: p.body, p: p)

        // Head
        blob(&c, circle(152, 22 + bob, 11), p.ear, o)
        if p.details { c.fill(circle(153, 24 + bob, 5.5), with: .color(p.belly)) }
        blob(&c, oval(138, 18 + bob, 62, 56), p.body, o)
        guard p.details else { return }
        c.fill(oval(168, 42 + bob, 34, 26), with: .color(p.belly))
        let headSpots: [(CGFloat, CGFloat)] = [(148, 30), (160, 24), (146, 46), (174, 22)]
        for s in headSpots {
            c.fill(oval(s.0, s.1 + bob, 6, 7), with: .color(p.spot))
        }
        c.fill(oval(171, 30 + bob, 9, 12), with: .color(o))
        c.fill(circle(174, 33 + bob, 2), with: .color(.white))
        // Cheetah "tear mark"
        var tear = Path()
        tear.move(to: pt(175, 42 + bob))
        tear.addQuadCurve(to: pt(181, 60 + bob), control: pt(174, 52 + bob))
        c.stroke(tear, with: .color(p.spot), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        c.fill(oval(158, 50 + bob, 14, 8), with: .color(p.blush.opacity(0.75)))
        c.fill(oval(194, 44 + bob, 9, 7), with: .color(o))
        var mouth = Path()
        mouth.move(to: pt(196, 55 + bob))
        mouth.addQuadCurve(to: pt(186, 58 + bob), control: pt(192, 61 + bob))
        c.stroke(mouth, with: .color(o), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }

    private static func leg(_ c: inout GraphicsContext, hip: CGPoint, angle: Double, front: Bool, fill: Color, p: PipPalette) {
        let upper: CGFloat = 22
        let lower: CGFloat = 20
        let knee = pt(hip.x + CGFloat(sin(angle)) * upper, hip.y + CGFloat(cos(angle)) * upper)
        // Front legs fold backwards at the wrist, back legs fold forward at the hock.
        let fold = (front ? -1.0 : 1.0) * (0.25 + 0.55 * (1 - cos(angle * 2)) / 2)
        let a2 = angle + fold
        let foot = pt(knee.x + CGFloat(sin(a2)) * lower, knee.y + CGFloat(cos(a2)) * lower)
        var path = Path()
        path.move(to: hip)
        path.addLine(to: knee)
        path.addLine(to: foot)
        c.stroke(path, with: .color(p.outline), style: StrokeStyle(lineWidth: 15, lineCap: .round, lineJoin: .round))
        c.stroke(path, with: .color(fill), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
        c.fill(circle(foot.x, foot.y, 6.5), with: .color(p.outline))
        c.fill(circle(foot.x, foot.y, 4.2), with: .color(p.belly))
    }

    // MARK: - Paw print (used in backgrounds)

    static func pawPrint(at center: CGPoint, size s: CGFloat, rotation: Double) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: -0.45 * s, y: -0.1 * s, width: 0.9 * s, height: 0.75 * s))
        let toes: [(CGFloat, CGFloat)] = [(-0.55, -0.45), (-0.2, -0.75), (0.2, -0.75), (0.55, -0.45)]
        for (x, y) in toes {
            path.addEllipse(in: CGRect(x: x * s - 0.15 * s, y: y * s - 0.17 * s, width: 0.3 * s, height: 0.36 * s))
        }
        return path
            .applying(CGAffineTransform(rotationAngle: rotation))
            .applying(CGAffineTransform(translationX: center.x, y: center.y))
    }
}
