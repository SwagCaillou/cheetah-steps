import SwiftUI

/// "A golden ticket from Pip!": the popup free members see every 3 to 5 days (see SaleOffer), with
/// Lifetime for less than on the normal paywall.
///
/// No countdown and no "last chance" on purpose: the deal comes back, so that wouldn't be true.
struct SaleOfferView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PremiumStore.self) private var store
    @State private var checkout = Checkout()
    @State private var showPaywall = false
    @State private var showPrivacy = false
    /// The sheet is exactly as tall as its content, which depends on the language.
    @State private var height: CGFloat = 562

    var body: some View {
        ScrollView(showsIndicators: false) {
            content
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(hex: 0xFFF8EA).ignoresSafeArea())
        .presentationDetents([.height(height)])
        .presentationCornerRadius(34)
        .alert(item: $checkout.note) { note in
            Alert(title: Text(note.title), message: Text(note.message), dismissButton: .default(Text("OK")))
        }
        .sheet(isPresented: $showPrivacy) { PrivacyNoteView() }
        .paywallCover(isPresented: $showPaywall, deal: true) { dismiss() }
    }

    private var content: some View {
        VStack(spacing: 0) {
            TicketScene(price: store.dealPrice, normalPrice: store.lifetimePrice)
                .overlay(alignment: .topTrailing) {
                    RoundCloseButton { dismiss() }
                        .padding(18)
                        .accessibilityLabel("Close and continue for free")
                }

            Text("A golden ticket from Pip!")
                .font(.rounded(25, .black))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 16)
                .padding(.top, 8)
            Text("Every activity, friend, habitat and tip, unlocked for life.")
                .font(.rounded(15.5, .bold))
                .foregroundStyle(Theme.ink.opacity(0.62))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 34)
                .padding(.top, 5)

            Button {
                Task { if await checkout.buy(PremiumStore.lifetimeDealID, in: store) { dismiss() } }
            } label: {
                ZStack {
                    Text("Use my ticket for \(store.dealPrice)").opacity(checkout.busy ? 0 : 1)
                    if checkout.busy { ProgressView().tint(.white) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .disabled(checkout.busy)
            .padding(.horizontal, 24)
            .padding(.top, 24)

            Text("One-time payment. No subscription.")
                .font(.rounded(12, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.5))
                .padding(.top, 9)

            Button("See everything in Premium") {
                Haptics.soft()
                showPaywall = true
            }
            .font(.rounded(15, .heavy))
            .foregroundStyle(Theme.brandText)
            .buttonStyle(SquishStyle())
            .padding(.vertical, 11)

            PurchaseLinks(onRestore: {
                Task { if await checkout.restore(in: store) { dismiss() } }
            }, onPrivacy: { showPrivacy = true })
            .disabled(checkout.busy)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .background {
            // The rays come from behind the ticket and fade out below the texts.
            GeometryReader { geo in
                let k = geo.size.width / TicketScene.size.width
                SunRays()
                    .frame(width: 900 * k, height: 900 * k)
                    .position(x: TicketScene.middle.x * k, y: TicketScene.middle.y * k)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

// MARK: - The ticket

/// A ticket: a rounded card with two round bites taken out of its edge. They sit at the top and the
/// bottom where the stub tears off, or in the middle of both sides.
struct TicketShape: Shape {
    var corner: CGFloat
    var bite: CGFloat
    /// Where the stub starts, from 0 (left) to 1 (right). nil = bites in the sides instead.
    var stubAt: CGFloat? = nil

    func path(in rect: CGRect) -> Path {
        let bites: [CGPoint]
        if let stubAt {
            let x = rect.minX + rect.width * stubAt
            bites = [CGPoint(x: x, y: rect.minY), CGPoint(x: x, y: rect.maxY)]
        } else {
            bites = [CGPoint(x: rect.minX, y: rect.midY), CGPoint(x: rect.maxX, y: rect.midY)]
        }
        return bites.reduce(Path(roundedRect: rect, cornerRadius: corner, style: .continuous)) { path, p in
            path.subtracting(Path(ellipseIn: CGRect(x: p.x - bite, y: p.y - bite, width: bite * 2, height: bite * 2)))
        }
    }
}

/// The golden ticket's colors, also used by the small ticket on the Premium page.
enum TicketGold {
    static let paper = LinearGradient(colors: [Color(hex: 0xFFE592), Color(hex: 0xFCCA60), Color(hex: 0xF1A73E)],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
    /// The paper's thickness, below the ticket.
    static let edge = Color(hex: 0xD48A2C)
    static let shadow = Color(hex: 0x78460A)
    static let price = Color(hex: 0x3B2410)
    static let print = Color(hex: 0x7A3F07)
}

/// The ticket pops in with confetti, Pip pops up in its corner, and every few seconds a shine glides
/// over the gold. Drawn on a board of 375 x 286 points and scaled to whatever width it gets.
private struct TicketScene: View {
    var price: String
    var normalPrice: String

    static let size = CGSize(width: 375, height: 286)
    /// The middle of the ticket. The rays and the confetti come from here.
    static let middle = CGPoint(x: 187.5, y: 164)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / Self.size.width
            TimelineView(.animation(paused: reduceMotion)) { timeline in
                let motion = TicketMotion(time: reduceMotion ? nil : timeline.date.timeIntervalSince(start) / Demo.slowMotion)
                ZStack {
                    ForEach(TicketConfetti.all) { piece in
                        let place = motion.place(of: piece)
                        RoundedRectangle(cornerRadius: 2 * k)
                            .fill(piece.color)
                            .frame(width: piece.size.width * k, height: piece.size.height * k)
                            .rotationEffect(place.angle)
                            .opacity(place.opacity)
                            .position(x: place.x * k, y: place.y * k)
                    }
                    GoldenTicket(price: price, normalPrice: normalPrice, k: k,
                                 pipHides: motion.pipHides, shineAt: motion.shineAt, sparkles: motion.sparkles)
                        .scaleEffect(motion.scale)
                        .rotation3DEffect(motion.turn, axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                        .rotationEffect(motion.tilt)
                        .opacity(motion.opacity)
                        .position(x: Self.middle.x * k, y: Self.middle.y * k)
                }
            }
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lifetime Premium is \(price) instead of \(normalPrice).")
        .onAppear { start = .now }
    }
}

/// Where everything in the ticket's picture is at a moment in time.
private struct TicketMotion {
    /// Seconds since the popup opened. nil = everything has landed and stands still.
    var time: Double?

    /// From 0 to 1 like a spring that starts at `start`: a little past the end, then back.
    private func spring(from start: Double, speed: Double = 7.5, bounce: Double = 9.5) -> Double {
        guard let time else { return 1 }
        let t = time - start
        guard t > 0 else { return 0 }
        return 1 - exp(-speed * t) * (cos(bounce * t) + speed / bounce * sin(bounce * t))
    }

    // MARK: The ticket

    // The popup itself needs about half a second to slide up, so the ticket starts a bit later.
    private static let ticketStarts = 0.3

    private var landed: Double { spring(from: Self.ticketStarts) }
    /// Seconds since the ticket came to rest.
    private var hanging: Double { max((time ?? 0) - 1.15, 0) }

    var scale: CGFloat { 0.35 + 0.65 * CGFloat(landed) }
    var opacity: Double {
        guard let time else { return 1 }
        return min(max((time - Self.ticketStarts) / 0.12, 0), 1)
    }
    /// The ticket lies a little crooked, and sways a tiny bit as if it hangs in the air.
    var tilt: Angle { .degrees(-5 - 22 * (1 - landed) + 0.8 * sin(hanging * 1.3)) }
    /// It turns to the front while it pops in, like a card that is flipped over.
    var turn: Angle { .degrees(70 * (1 - landed) + 3 * sin(hanging * 0.95)) }

    /// How far below the ticket's edge Pip still hides: 1 = completely, 0 = peeking out.
    var pipHides: CGFloat { 1 - CGFloat(spring(from: 0.77)) }

    // MARK: The confetti

    struct Place {
        var x, y: CGFloat
        var angle: Angle
        var opacity: Double
    }

    /// The pieces shoot out from behind the ticket, then float in the air.
    func place(of piece: TicketConfetti) -> Place {
        let out = spring(from: 0.43, speed: 5, bounce: 6.2)
        let middle = TicketScene.middle
        let bob: Double = time.map { 2.5 * sin($0 * 1.6 + Double(piece.x)) } ?? 0
        let wiggle: Double = time.map { 8 * sin($0 * 1.2 + Double(piece.x)) } ?? 0
        return Place(x: middle.x + (piece.x - middle.x) * CGFloat(out),
                     y: middle.y + (piece.y - middle.y) * CGFloat(out) + CGFloat(bob),
                     angle: .degrees(piece.angle + 200 * (1 - out) + wiggle),
                     opacity: min(max(out * 2, 0), 1))
    }

    // MARK: The shine

    private static let shineEvery = 4.6, shineLasts = 1.05

    /// Seconds since the last shine started, nil before the first one.
    private var sinceShine: Double? {
        guard let time, time >= 1.3 else { return nil }
        return (time - 1.3).truncatingRemainder(dividingBy: Self.shineEvery)
    }

    /// The middle of the shine on the ticket's board, nil while there is none. It starts and ends
    /// completely beside the ticket.
    var shineAt: CGFloat? {
        guard let sinceShine, sinceShine < Self.shineLasts else { return nil }
        let p = sinceShine / Self.shineLasts
        let eased = p * p * (3 - 2 * p)
        return -75 + 478 * CGFloat(eased)
    }

    /// How big each of the three sparkles is, 0 to 1. They flash when the shine passes them.
    var sparkles: [CGFloat] {
        guard let sinceShine else { return [0, 0, 0] }
        return [0.07, 0.38, 0.51].map { delay in
            let p = (sinceShine - delay) / 0.9
            return p > 0 && p < 1 ? CGFloat(sin(.pi * p)) : 0
        }
    }
}

/// One piece of confetti around the ticket, in the colors of the five activities.
private struct TicketConfetti: Identifiable {
    let id: Int
    let x, y: CGFloat
    let size: CGSize
    let angle: Double
    let color: Color

    static let all: [TicketConfetti] = [
        .init(id: 0, x: 42, y: 46.5, size: CGSize(width: 8, height: 13), angle: 24, color: ActivityKind.running.color),
        .init(id: 1, x: 95.5, y: 29.5, size: CGSize(width: 7, height: 11), angle: -30, color: ActivityKind.cycling.color),
        .init(id: 2, x: 175, y: 23, size: CGSize(width: 6, height: 10), angle: 12, color: Theme.sprint),
        .init(id: 3, x: 266, y: 34.5, size: CGSize(width: 8, height: 13), angle: 40, color: ActivityKind.dancing.color),
        .init(id: 4, x: 17.5, y: 211.5, size: CGSize(width: 7, height: 11), angle: -18, color: ActivityKind.swimming.color),
        .init(id: 5, x: 354, y: 252.5, size: CGSize(width: 8, height: 13), angle: 20, color: ActivityKind.running.color),
        .init(id: 6, x: 25, y: 274, size: CGSize(width: 7, height: 11), angle: 50, color: ActivityKind.dancing.color),
        .init(id: 7, x: 305.5, y: 273, size: CGSize(width: 7, height: 11), angle: -40, color: ActivityKind.cycling.color),
    ]
}

/// The ticket itself, on a board of 328 x 196 points: the price on the left, and Pip on the stub.
private struct GoldenTicket: View {
    var price: String
    var normalPrice: String
    /// Points on the screen for one point on the board.
    var k: CGFloat
    /// 1 = Pip hides below the edge, 0 = Pip peeks out.
    var pipHides: CGFloat
    var shineAt: CGFloat?
    var sparkles: [CGFloat]

    private var shape: TicketShape { TicketShape(corner: 22 * k, bite: 12 * k, stubAt: 210 / 328) }

    var body: some View {
        ZStack {
            shape.fill(TicketGold.paper)
            StubPaws(k: k)
            if let shineAt {
                LinearGradient(colors: [.white.opacity(0), .white.opacity(0.62), .white.opacity(0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: 80 * k, height: 280 * k)
                    .rotationEffect(.degrees(18))
                    .position(x: shineAt * k, y: 98 * k)
            }
            // Light catches the top edge.
            shape.stroke(LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0.15), .white.opacity(0)],
                                        startPoint: .top, endPoint: .bottom), lineWidth: 1.6 * k)
            TicketPrint(price: price, normalPrice: normalPrice, k: k)
            sparkle(0, x: 26, y: 22, size: 27)
            sparkle(1, x: 178, y: 166, size: 17)
            sparkle(2, x: 302, y: 40, size: 20)
            PipFaceView()
                .frame(width: 102 * k)
                .clipShape(WithoutTailTip())
                .stickerOutline(.white, width: 1.05 * k)
                // The picture ends 7 points below the ticket, so there's no gap when she bounces.
                .position(x: 270.5 * k, y: (162.8 + 84 * pipHides) * k)
        }
        .frame(width: 328 * k, height: 196 * k)
        .clipShape(shape)
        .background {
            shape.fill(TicketGold.edge)
                .offset(y: 3.5 * k)
                .shadow(color: TicketGold.shadow.opacity(0.3), radius: 9 * k, y: 9 * k)
        }
    }

    private func sparkle(_ i: Int, x: CGFloat, y: CGFloat, size: CGFloat) -> some View {
        IconView(.sparkle, size: size * k)
            .foregroundStyle(.white)
            .scaleEffect(max(sparkles[i], 0.01))
            .opacity(sparkles[i] > 0 ? 1 : 0)
            .position(x: x * k, y: y * k)
    }
}

/// Everything that is printed on the ticket.
private struct TicketPrint: View {
    var price: String
    var normalPrice: String
    var k: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15 * k, style: .continuous)
                .strokeBorder(.white.opacity(0.65), lineWidth: 2 * k)
                .frame(width: 188 * k, height: 178 * k)
                .position(x: 103 * k, y: 98 * k)
            // The dotted line where the stub tears off.
            Path { p in
                p.move(to: CGPoint(x: 210 * k, y: 21 * k))
                p.addLine(to: CGPoint(x: 210 * k, y: 177 * k))
            }
            .stroke(.white.opacity(0.95), style: StrokeStyle(lineWidth: 3.2 * k, lineCap: .round, dash: [0.01, 9.15 * k]))

            Text("LIFETIME PASS")
                .font(.rounded(13.5 * k, .black))
                .tracking(2.5 * k)
                .foregroundStyle(TicketGold.print)
                .frame(width: 164 * k)
                .position(x: 104 * k, y: 45.5 * k)
            PriceTag(price: price, k: k)
                .foregroundStyle(TicketGold.price)
                .frame(width: 170 * k)
                .position(x: 103 * k, y: 94.5 * k)
            Text("instead of \(Text(normalPrice).strikethrough())")
                .font(.rounded(15.5 * k, .heavy))
                .foregroundStyle(TicketGold.print)
                .frame(width: 164 * k)
                .position(x: 103 * k, y: 147 * k)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.4)
    }
}

/// The price in big letters, with small raised cents like on a price tag in a shop.
private struct PriceTag: View {
    var price: String
    /// Points on the screen for one point on the board.
    var k: CGFloat

    var body: some View {
        // The biggest size that fits: "$15" takes a lot less room than "R$ 79,90".
        ViewThatFits(in: .horizontal) {
            ForEach([74, 66, 58, 51, 45, 39, 33, 28] as [CGFloat], id: \.self) { size in
                Text(letters(size: size * k))
            }
        }
    }

    private func letters(size: CGFloat) -> AttributedString {
        // Two digits after a point or a comma are cents: "$14.99", "14,99 €". "¥2,300" has none.
        let parts = price.firstMatch(of: #/^(.*\d)[.,](\d\d)(\D*)$/#)?.output
        let main = parts?.1 ?? price[...]
        // The letters stand close together, except before the cents.
        var tag = piece(main.dropLast(), size: size, tracking: -0.04 * size) + piece(main.suffix(1), size: size)
        if let parts {
            tag += piece(parts.2, size: 0.45 * size, raised: 0.33 * size)
            tag += piece(parts.3, size: 0.6 * size)   // " €"
        }
        return tag
    }

    private func piece(_ text: Substring, size: CGFloat, tracking: CGFloat = 0, raised: CGFloat = 0) -> AttributedString {
        var piece = AttributedString(text)
        piece.font = Font.rounded(size, .black)
        piece.tracking = tracking
        piece.baselineOffset = raised
        return piece
    }
}

/// Faint paw prints on the stub, like the pattern on real tickets.
private struct StubPaws: View {
    var k: CGFloat

    var body: some View {
        Canvas { ctx, _ in
            for row in 0..<7 {
                for column in 0..<3 {
                    let x = 238 + CGFloat(column) * 31 + (row % 2 == 0 ? 0 : 15.5)
                    let y = 14 + CGFloat(row) * 25
                    let paw = PipArt.pawPrint(at: CGPoint(x: x * k, y: y * k), size: 9.5 * k,
                                              rotation: (row + column) % 2 == 0 ? -0.28 : 0.21)
                    ctx.fill(paw, with: .color(.white.opacity(0.26)))
                }
            }
        }
    }
}

/// Leaves out the lower left corner of the picture of Pip's face. The tip of the tail is in it, and on
/// the ticket that would look like a stray brown spot.
private struct WithoutTailTip: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height * 0.735))
        p.addRect(CGRect(x: rect.minX + rect.width * 0.078, y: rect.minY + rect.height * 0.73,
                         width: rect.width * 0.922, height: rect.height * 0.27))
        return p
    }
}

/// Soft golden rays that turn very slowly and fade out toward the edge.
private struct SunRays: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turning = false

    var body: some View {
        Rays()
            .fill(EllipticalGradient(stops: [.init(color: Theme.gold.opacity(0.3), location: 0),
                                             .init(color: Theme.gold.opacity(0.225), location: 0.35),
                                             .init(color: Theme.gold.opacity(0), location: 0.62)]))
            .rotationEffect(.degrees(turning ? 360 : 0))
            .animation(.linear(duration: 150 * Demo.slowMotion).repeatForever(autoreverses: false), value: turning)
            .onAppear { if !reduceMotion { turning = true } }
    }

    private struct Rays: Shape {
        func path(in rect: CGRect) -> Path {
            let middle = CGPoint(x: rect.midX, y: rect.midY), radius = rect.width / 2
            var p = Path()
            for i in 0..<20 {
                let from = Angle.degrees(Double(i) * 18 + 4)
                p.move(to: middle)
                p.addArc(center: middle, radius: radius, startAngle: from, endAngle: from + .degrees(9), clockwise: false)
                p.closeSubpath()
            }
            return p
        }
    }
}

#Preview {
    Color.gray.sheet(isPresented: .constant(true)) { SaleOfferView().environment(PremiumStore()) }
}
