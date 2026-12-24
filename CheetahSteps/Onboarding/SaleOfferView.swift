import SwiftUI

/// "Pip raced back with a deal!": the popup free members see every 3 to 5 days (see SaleOffer), with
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
    @State private var height: CGFloat = 612

    var body: some View {
        ScrollView(showsIndicators: false) {
            content
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.background.ignoresSafeArea())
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
            DealScene(price: store.dealPrice, normalPrice: store.lifetimePrice,
                      twoYearsPrice: store.lifetimeAnchor, percentOff: store.dealPercentOff)
                .overlay(alignment: .topTrailing) {
                    RoundCloseButton { dismiss() }
                        .padding(12)
                        .accessibilityLabel("Close and continue for free")
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

            Text("Pip raced back with a deal!")
                .font(.rounded(25, .black))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.top, 16)
            Text("Lifetime Premium is \(store.dealPrice) instead of \(store.lifetimePrice).")
                .font(.rounded(15.5, .bold))
                .foregroundStyle(Theme.ink.opacity(0.62))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 20)
                .padding(.top, 2)

            features
                .padding(.horizontal, 18)
                .padding(.top, 16)

            Button {
                Task { if await checkout.buy(PremiumStore.lifetimeDealID, in: store) { dismiss() } }
            } label: {
                ZStack {
                    Text("Unlock for \(store.dealPrice)").opacity(checkout.busy ? 0 : 1)
                    if checkout.busy { ProgressView().tint(.white) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .disabled(checkout.busy)
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Text(PaywallView.dealSmallPrint(store))
                .font(.rounded(11, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.5))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            Button("See everything in Premium") {
                Haptics.soft()
                showPaywall = true
            }
            .font(.rounded(15, .heavy))
            .foregroundStyle(Theme.brandText)
            .buttonStyle(SquishStyle())
            .padding(.vertical, 10)

            PurchaseLinks(onRestore: {
                Task { if await checkout.restore(in: store) { dismiss() } }
            }, onPrivacy: { showPrivacy = true })
            .disabled(checkout.busy)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: What you get

    private static let friends = String(localized: "New animal friends")
    private static let tips = String(localized: "55+ healthy tips")
    private static let activities = String(localized: "All 5 activities")
    private static let habitats = String(localized: "All 6 habitats")

    /// Two by two, or four in a row below each other in languages that need more room.
    private var features: some View {
        ViewThatFits(in: .horizontal) {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow { check(Self.activities); check(Self.friends) }
                GridRow { check(Self.habitats); check(Self.tips) }
            }
            VStack(alignment: .leading, spacing: 9) {
                check(Self.activities)
                check(Self.friends)
                check(Self.habitats)
                check(Self.tips)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .softCard(radius: 24)
    }

    private func check(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.system(size: 9.5, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 19, height: 19)
                .background(Circle().fill(Theme.sprint))
            Text(text)
                .font(.rounded(14.5, .bold))
                .foregroundStyle(Theme.ink.opacity(0.82))
                .lineLimit(1)
        }
    }
}

// MARK: - The picture

/// Pip racing over the savanna while the price tag swings on its string.
/// Drawn for a card of 339 x 232 points and scaled to whatever width it gets.
private struct DealScene: View {
    var price: String
    var normalPrice: String
    var twoYearsPrice: String
    var percentOff: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    private static let size = CGSize(width: 339, height: 232)

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / Self.size.width
            ZStack(alignment: .topLeading) {
                HabitatScene(habitat: .savanna, focusY: 0.573)
                    .frame(width: 470 * k, height: geo.size.height)
                    .position(x: 177 * k, y: geo.size.height / 2)
                // Low sun behind Pip.
                EllipticalGradient(colors: [Color(hex: 0xFFFAE1).opacity(0.85), Color(hex: 0xFFFAE1).opacity(0)])
                    .frame(width: 230 * k, height: 190 * k)
                    .offset(x: 18 * k, y: 32 * k)
                Ellipse()
                    .fill(Theme.shadow.opacity(0.24))
                    .frame(width: 146 * k, height: 11 * k)
                    .offset(x: 40 * k, y: 215 * k)
                TimelineView(.animation(paused: reduceMotion)) { timeline in
                    let t = reduceMotion ? 60 : timeline.date.timeIntervalSince(start)
                    ZStack(alignment: .topLeading) {
                        SpeedLines(t: t, k: k)
                        PriceTag(price: price, normalPrice: normalPrice, twoYearsPrice: twoYearsPrice,
                                 percentOff: percentOff, k: k)
                            .rotationEffect(.degrees(Self.swing(at: t)), anchor: .top)
                            .offset(x: 174 * k, y: -34 * k)
                    }
                }
                pip
                    .frame(width: 194 * k)
                    .stickerOutline(.white, width: 3 * k)
                    .offset(x: 14 * k, y: 78 * k)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { start = .now }
    }

    @ViewBuilder private var pip: some View {
        if reduceMotion {
            PipArtworkImage(name: "PipRun0", palette: .color, aspect: PipStyle.runAspect)
        } else {
            PipRunnerView()
        }
    }

    /// The tag's angle: it drops in with a big swing that calms down into a gentle sway.
    private static func swing(at t: Double) -> Double {
        let sway = 1.8 * sin(t * 1.7)
        let drop = 15 * exp(-1.3 * t) * cos(t * 5)
        return sway + drop - 7
    }
}

/// Three short white lines rushing past behind Pip.
private struct SpeedLines: View {
    var t: Double
    var k: CGFloat

    /// Height in the picture, length, and how far through its trip each line starts.
    private let lines: [(y: CGFloat, length: CGFloat, head: Double)] = [(112, 24, 0), (141, 15, 0.45), (176, 13, 0.75)]

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(lines.indices, id: \.self) { i in
                let trip = CGFloat((t * 1.5 + lines[i].head).truncatingRemainder(dividingBy: 1))
                Capsule()
                    .fill(.white)
                    .frame(width: lines[i].length * k, height: 4 * k)
                    .opacity(0.9 * sin(trip * .pi))
                    .offset(x: (46 - 52 * trip) * k, y: lines[i].y * k)
            }
        }
    }
}

/// A paper price tag on a string: Lifetime, the deal price, and what it costs otherwise.
/// Drawn on a board of 128 x 256 points with the string's knot at the top.
private struct PriceTag: View {
    var price: String
    var normalPrice: String
    var twoYearsPrice: String
    var percentOff: Int
    var k: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            Capsule()
                .fill(Color(hex: 0x7A4A22))
                .frame(width: 3 * k, height: 98 * k)
            TagOutline()
                .fill(.white)
                .shadow(color: Color(hex: 0x50280A).opacity(0.28), radius: 5 * k, y: 5 * k)
            TagOutline(inset: 6)
                .stroke(Color(hex: 0xFFC98F), style: StrokeStyle(lineWidth: 2.3 * k, dash: [4.6 * k, 4.6 * k]))
            Circle()
                .fill(Color(hex: 0x8A4B1C))
                .frame(width: 8.2 * k, height: 8.2 * k)
                .padding(3.3 * k)
                .background(Circle().fill(Color(hex: 0xE9B27A)))
                .offset(y: 92 * k)
            // The string runs through the hole.
            Capsule()
                .fill(Color(hex: 0x7A4A22))
                .frame(width: 3 * k, height: 99 * k)

            VStack(spacing: 0) {
                Text("Lifetime")
                    .font(.rounded(14 * k, .heavy))
                    .foregroundStyle(Theme.brandText)
                    .frame(maxWidth: 74 * k)
                Text(price)
                    .font(.rounded(44 * k, .black))
                    .kerning(-1.2 * k)
                    .foregroundStyle(Theme.ink)
                    .padding(.vertical, -9 * k)
                HStack(spacing: 5 * k) {
                    Text(twoYearsPrice).strikethrough()
                    Text(normalPrice).strikethrough()
                }
                .font(.rounded(12 * k, .heavy))
                .foregroundStyle(Theme.ink.opacity(0.5))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.45)
            .frame(width: 92 * k)
            .offset(y: 114 * k)

            // "68 % RABATT" is a lot longer than "68% OFF".
            let sticker = String(localized: "\(percentOff)% OFF")
            Text(sticker)
                .font(.rounded((sticker.count > 9 ? 12.5 : 14) * k, .black))
                .foregroundStyle(.white)
                .fixedSize()
                .padding(.horizontal, 12 * k)
                .padding(.vertical, 5.5 * k)
                .background {
                    Capsule().fill(ActivityKind.running.color)
                        .background(Capsule().fill(Color(red: 0.43, green: 0.66, blue: 0.4)).offset(y: 2.5 * k))
                }
                .offset(x: 9 * k, y: 212 * k)
        }
        .frame(width: 128 * k, height: 256 * k, alignment: .top)
    }
}

/// The tag's shape: a rounded card whose top corners are cut off toward the hole.
private struct TagOutline: Shape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        // Drawn on the 128 x 256 board, then scaled.
        let left = 9.1 + inset, right = 118.9 - inset, bottom = 226.6 - inset
        let top = 69.0 + inset * 1.35, shoulder = 142.0 + inset * 0.6
        let corner = 18.3 - inset * 0.75
        var p = Path()
        p.move(to: CGPoint(x: left + 10.3, y: shoulder - 25.1))
        p.addLine(to: CGPoint(x: 50.3, y: top + 14.7))
        p.addQuadCurve(to: CGPoint(x: 77.7, y: top + 14.7), control: CGPoint(x: 64, y: top))
        p.addLine(to: CGPoint(x: right - 10.3, y: shoulder - 25.1))
        p.addQuadCurve(to: CGPoint(x: right, y: shoulder), control: CGPoint(x: right, y: shoulder - 13.7))
        p.addLine(to: CGPoint(x: right, y: bottom - corner))
        p.addQuadCurve(to: CGPoint(x: right - corner, y: bottom), control: CGPoint(x: right, y: bottom))
        p.addLine(to: CGPoint(x: left + corner, y: bottom))
        p.addQuadCurve(to: CGPoint(x: left, y: bottom - corner), control: CGPoint(x: left, y: bottom))
        p.addLine(to: CGPoint(x: left, y: shoulder))
        p.addQuadCurve(to: CGPoint(x: left + 10.3, y: shoulder - 25.1), control: CGPoint(x: left, y: shoulder - 13.7))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 128, y: rect.height / 256))
    }
}

#Preview {
    Color.gray.sheet(isPresented: .constant(true)) { SaleOfferView().environment(PremiumStore()) }
}
