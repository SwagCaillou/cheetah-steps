import SwiftUI
import StoreKit

/// The Premium screen. Shown at the end of onboarding, and from any lock in the app.
///
/// Top to bottom: sliding feature pictures, title, Lifetime card (picked first), "$0.00 due now"
/// trial card, then "Everything in Premium". The buy button stays pinned at the bottom.
/// The X always works and carries on as a free member.
struct PaywallView: View {
    /// Opened from Pip's golden ticket: Lifetime is sold for the lower price here too.
    var deal = false
    /// X pressed: carry on as a free member.
    var onClose: () -> Void
    /// Bought or restored.
    var onUnlocked: () -> Void

    enum Plan { case lifetime, trial }

    @Environment(PremiumStore.self) private var store
    @State private var plan: Plan = Demo.shot == "paywallTrial" ? .trial : .lifetime
    @State private var slide: Int? = 0
    @State private var checkout = Checkout()
    @State private var showPrivacy = false

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        carousel
                        Text("Become a Pip pack leader!")
                            .font(.rounded(26, .heavy))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                            .padding(.top, 14)

                        VStack(spacing: 12) {
                            lifetimeCard
                            trialCard
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 16)

                        PremiumFeatureList()
                            .id("features")
                            .padding(.horizontal, 24)
                            .padding(.top, 34)
                    }
                    .padding(.bottom, 190)
                }
                .onAppear {
                    if Demo.shot == "paywallFeatures" { proxy.scrollTo("features", anchor: .top) }
                }
            }

            bottomBar
        }
        .background(Theme.background.ignoresSafeArea())
        .overlay(alignment: .top) {
            // Next to the X, above the pictures.
            if deal { dealTicket.padding(.leading, 60).padding(.trailing, 16).padding(.top, 5) }
        }
        .overlay(alignment: .topLeading) {
            RoundCloseButton(action: onClose)
                .padding(.leading, 18)
                .padding(.top, 6)
                .accessibilityLabel("Close and continue for free")
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: plan)
        .alert(item: $checkout.note) { note in
            Alert(title: Text(note.title), message: Text(note.message), dismissButton: .default(Text("OK")))
        }
        .sheet(isPresented: $showPrivacy) { PrivacyNoteView() }
        .task {
            guard Demo.shot.isEmpty else { return }
            // Slide to the next feature picture every few seconds.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.8))
                withAnimation(.spring(response: 0.6, dampingFraction: 0.86)) {
                    slide = ((slide ?? 0) + 1) % PremiumSlide.all.count
                }
            }
        }
    }

    // MARK: Feature pictures

    private static let peach = Color(red: 1, green: 0.91, blue: 0.79)

    private var carousel: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let cardWidth: CGFloat = 230
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(PremiumSlide.all.indices, id: \.self) { i in
                            PremiumSlideCard(slide: PremiumSlide.all[i], isCurrent: slide == i)
                                .frame(width: cardWidth, height: 200)
                                .id(i)
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.horizontal, max((geo.size.width - cardWidth) / 2, 0), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $slide, anchor: .center)
                .scrollClipDisabled()   // otherwise the white edges and soft shadows are cut off
            }
            .frame(height: 214)

            Text(PremiumSlide.all[slide ?? 0].caption)
                .font(.rounded(15, .heavy))
                .foregroundStyle(Theme.goldDeep)
                .contentTransition(.opacity)
                .animation(.easeInOut(duration: 0.25), value: slide)
            HStack(spacing: 6) {
                ForEach(PremiumSlide.all.indices, id: \.self) { i in
                    Capsule()
                        .fill(i == (slide ?? 0) ? Theme.sprint : Theme.ink.opacity(0.15))
                        .frame(width: i == (slide ?? 0) ? 18 : 7, height: 7)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: slide)
        }
        .padding(.top, 52)
        .padding(.bottom, 16)
        .background(LinearGradient(colors: [Self.peach, Theme.background], startPoint: .top, endPoint: .bottom))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34, style: .continuous))
        // The color carries on behind the clock and battery, also when the page is pulled down.
        .background(alignment: .top) { Self.peach.frame(height: 500).offset(y: -499) }
    }

    // MARK: Plan cards

    private var lifetimeCard: some View {
        planCard(.lifetime,
                 title: String(localized: "Lifetime, pay once"),
                 detail: deal ? AnyView(dealPrices) : AnyView(
                    HStack(spacing: 5) {
                        Text(store.lifetimeAnchor).strikethrough().foregroundStyle(Theme.ink.opacity(0.35))
                        Text("\(store.lifetimePrice) · no subscription")
                    }),
                 bullets: [String(localized: "One payment, yours forever"), String(localized: "Every future friend and habitat")],
                 sticker: deal ? String(localized: "\(store.dealPercentOff)% OFF") : String(localized: "60% OFF"))
    }

    /// "$47.76 $17.99 $15", with the first two crossed out.
    private var dealPrices: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Group {
                Text(store.lifetimeAnchor).strikethrough()
                Text(store.lifetimePrice).strikethrough()
            }
            .foregroundStyle(Theme.ink.opacity(0.35))
            Text(store.dealPrice)
                .font(.rounded(23, .black))
                .foregroundStyle(Theme.ink)
        }
    }

    /// A small golden ticket, like the big one on the popup, with the price it gives.
    private var dealTicket: some View {
        let shape = TicketShape(corner: 12, bite: 5.5)
        return HStack(spacing: 8) {
            IconView(.paw, size: 13)
            Text("Pip's ticket: \(store.dealPrice) instead of \(store.lifetimePrice)")
                .font(.rounded(14.5, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(TicketGold.print)
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background {
            shape.fill(TicketGold.paper)
                .background(shape.fill(TicketGold.edge).offset(y: 3))
                .shadow(color: TicketGold.shadow.opacity(0.25), radius: 7, y: 5)
        }
    }

    private var trialCard: some View {
        planCard(.trial,
                 title: store.trialEligible ? String(localized: "$0.00 due now") : String(localized: "Monthly"),
                 detail: AnyView(Text(store.trialEligible
                                      ? String(localized: "\(store.trialLength) free, then \(store.monthlyPrice)/month")
                                      : String(localized: "\(store.monthlyPrice) a month"))),
                 bullets: store.trialEligible
                    ? [String(localized: "No payment until your trial ends"), String(localized: "We'll remind you before it ends"), String(localized: "Cancel any time")]
                    : [String(localized: "Renews every month"), String(localized: "Cancel any time")],
                 sticker: nil)
    }

    private func planCard(_ p: Plan, title: String, detail: AnyView, bullets: [String], sticker: String?) -> some View {
        let selected = plan == p
        return Button {
            Haptics.soft()
            plan = p
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.rounded(19, .heavy))
                    .foregroundStyle(Theme.ink)
                detail
                    .font(.rounded(14, .bold))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                if selected {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(bullets, id: \.self) { b in
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .black))
                                    .foregroundStyle(Theme.sprint)
                                Text(b)
                                    .font(.rounded(13, .bold))
                                    .foregroundStyle(Theme.ink.opacity(0.7))
                            }
                        }
                    }
                    .padding(.top, 6)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(selected ? Color(red: 1, green: 0.945, blue: 0.88) : Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.sprint, lineWidth: selected ? 2.5 : 0)
            )
            .overlay(alignment: .topTrailing) {
                ZStack {
                    Circle().stroke(Theme.ink.opacity(0.2), lineWidth: 2).opacity(selected ? 0 : 1)
                    Circle().fill(Theme.sprint).opacity(selected ? 1 : 0)
                    Circle().fill(.white).frame(width: 8, height: 8).opacity(selected ? 1 : 0)
                }
                .frame(width: 22, height: 22)
                .padding(16)
            }
            .overlay(alignment: .topTrailing) {
                if let sticker {
                    Text(sticker)
                        .font(.rounded(12, .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(ActivityKind.running.color))
                        .shadow(color: Color(red: 0.43, green: 0.66, blue: 0.4), radius: 0, y: 2)
                        .rotationEffect(.degrees(4))
                        .offset(x: -48, y: -11)
                }
            }
        }
        .buttonStyle(SquishStyle())
    }

    // MARK: Buy button

    private var buttonTitle: String {
        switch plan {
        case .lifetime: return String(localized: "Unlock for \(deal ? store.dealPrice : store.lifetimePrice)")
        case .trial:
            guard store.trialEligible else { return String(localized: "Subscribe for \(store.monthlyPrice)/month") }
            return store.trialDays == 7 ? String(localized: "Start my free week") : String(localized: "Start my free trial")
        }
    }

    private var smallPrint: String {
        switch plan {
        case .lifetime:
            // For the ticket: what the "68% OFF" compares with, in words.
            return deal
                ? String(localized: "Pay once, no subscription. \(store.dealPercentOff)% less than 2 years of Monthly.")
                : String(localized: "One-time payment. No subscription.")
        case .trial:
            return store.trialEligible
                ? String(localized: "Free for \(store.trialLength), then \(store.monthlyPrice)/month. Renews automatically until you cancel in Settings.")
                : String(localized: "\(store.monthlyPrice)/month. Renews automatically until you cancel in Settings.")
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            Button {
                Task { await buy() }
            } label: {
                ZStack {
                    Text(buttonTitle).opacity(checkout.busy ? 0 : 1)
                    if checkout.busy { ProgressView().tint(.white) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .disabled(checkout.busy)
            .contentTransition(.opacity)

            Text(smallPrint)
                .font(.rounded(11, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.45))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            PurchaseLinks(onRestore: {
                Task { if await checkout.restore(in: store) { onUnlocked() } }
            }, onPrivacy: { showPrivacy = true })
            .disabled(checkout.busy)
        }
        .padding(.horizontal, 24)
        .padding(.top, 26)
        .padding(.bottom, 8)
        .background(
            LinearGradient(stops: [.init(color: Theme.background.opacity(0), location: 0),
                                   .init(color: Theme.background, location: 0.25)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    // MARK: Actions

    private func buy() async {
        let startsTrial = plan == .trial && store.trialEligible
        let id = switch plan {
        case .lifetime: deal ? PremiumStore.lifetimeDealID : PremiumStore.lifetimeID
        case .trial: PremiumStore.monthlyID
        }
        guard await checkout.buy(id, in: store) else { return }
        if startsTrial { await ReminderScheduler.scheduleTrialEndingReminder(trialDays: store.trialDays) }
        onUnlocked()
    }
}

/// The small links under every buy button.
struct PurchaseLinks: View {
    var onRestore: () -> Void
    var onPrivacy: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button("Restore", action: onRestore)
            Link("Terms", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            Button("Privacy", action: onPrivacy)
        }
        .font(.rounded(12, .bold))
        .foregroundStyle(Theme.ink.opacity(0.5))
    }
}

/// The round white X on the paywall and on Pip's deal.
struct RoundCloseButton: View {
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.soft()
            action()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.ink.opacity(0.6))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.white.opacity(0.92)))
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        }
        .buttonStyle(SquishStyle())
    }
}

// MARK: - Feature pictures

/// One sliding picture at the top of the paywall.
struct PremiumSlide {
    enum Art { case activities, tip, habitat, challenges, watch }
    let art: Art
    let caption: String

    static let all: [PremiumSlide] = [
        PremiumSlide(art: .activities, caption: String(localized: "5 activities fill Pip with color")),
        PremiumSlide(art: .tip, caption: String(localized: "55+ healthy tips")),
        PremiumSlide(art: .habitat, caption: String(localized: "6 habitats to explore")),
        PremiumSlide(art: .challenges, caption: String(localized: "Healthy challenges, coming soon")),
        PremiumSlide(art: .watch, caption: String(localized: "Pip on your Apple Watch")),
    ]
}

struct PremiumSlideCard: View {
    let slide: PremiumSlide
    var isCurrent: Bool

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(.white, lineWidth: 4))
            .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
            .scaleEffect(isCurrent ? 1 : 0.9)
            .rotationEffect(.degrees(isCurrent ? 0 : 3))
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: isCurrent)
    }

    @ViewBuilder private var content: some View {
        switch slide.art {
        case .activities:
            ZStack {
                Color(red: 1, green: 0.96, blue: 0.86)
                PipFillView(segments: ActivityKind.allCases.map {
                    FillSegment(id: $0.rawValue, color: $0.color, amount: 0.17)
                }, friend: .pip)
                .stickerOutline(Theme.outline.opacity(0.9), width: 2)
                .frame(height: 164)
            }
        case .tip:
            Image("Tip_walk_after_meals")
                .resizable()
                .scaledToFill()
        case .habitat:
            HabitatScene(habitat: .savanna, animated: isCurrent, focusY: 0.6)
                .overlay(alignment: .bottom) {
                    Image("PipSitting")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 96)
                        .stickerOutline(.white, width: 2)
                        .padding(.bottom, 10)
                }
                .allowsHitTesting(false)
        case .challenges:
            ZStack {
                LinearGradient(colors: [Color(red: 0.99, green: 0.89, blue: 0.93), Color(red: 1, green: 0.95, blue: 0.86)],
                               startPoint: .top, endPoint: .bottom)
                Image(systemName: "trophy.fill")
                    .font(.system(size: 92))
                    .foregroundStyle(LinearGradient(colors: [Theme.gold, Theme.goldDeep], startPoint: .top, endPoint: .bottom))
                    .offset(x: 34, y: -6)
                PipFaceView()
                    .frame(width: 84)
                    .offset(x: -48, y: 34)
            }
        case .watch:
            ZStack {
                Color(red: 0.88, green: 0.93, blue: 0.98)
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Theme.ink)
                    .frame(width: 118, height: 140)
                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(Theme.sprint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 92, height: 92)
                PipFaceView().frame(width: 58)
            }
        }
    }
}

// MARK: - Everything in Premium

/// The list under the plan cards: a little icon tile, a name and one line for each Premium feature.
struct PremiumFeatureList: View {
    struct Feature: Identifiable {
        let icon: String
        let tint: Color
        let title: String
        let detail: String
        var id: String { title }
    }

    static let features: [Feature] = [
        Feature(icon: "🏃", tint: Color(red: 1, green: 0.94, blue: 0.79), title: String(localized: "5 activities to track"),
                detail: String(localized: "Walk, run, cycle, swim and dance, each in its own color inside Pip")),
        Feature(icon: "🐢", tint: Color(red: 0.9, green: 0.96, blue: 0.88), title: String(localized: "New animal friends"),
                detail: String(localized: "Terry the turtle joins first, with more friends on the way")),
        Feature(icon: "🏝️", tint: Color(red: 0.87, green: 0.94, blue: 0.96), title: String(localized: "6 habitats to explore"),
                detail: String(localized: "From a quiet pond to a starry night sky")),
        Feature(icon: "🏆", tint: Color(red: 0.98, green: 0.89, blue: 0.93), title: String(localized: "Healthy challenges"),
                detail: String(localized: "Fun multi-day goals, coming soon")),
        Feature(icon: "💡", tint: Color(red: 1, green: 0.94, blue: 0.79), title: String(localized: "55+ healthy tips"),
                detail: String(localized: "Three fresh tips every day, backed by real studies")),
        Feature(icon: "⌚️", tint: Color(red: 0.91, green: 0.9, blue: 0.98), title: String(localized: "Apple Watch app"),
                detail: String(localized: "Add activities from your wrist, plus a Pip face badge")),
        Feature(icon: "📅", tint: Color(red: 0.99, green: 0.9, blue: 0.84), title: String(localized: "Edit your history"),
                detail: String(localized: "Add a walk you forgot or fix an earlier day")),
        Feature(icon: "🖼️", tint: Color(red: 0.87, green: 0.94, blue: 0.96), title: String(localized: "Shareable recap card"),
                detail: String(localized: "Your day as a picture, set in your favorite habitat")),
        Feature(icon: "✨", tint: Color(red: 0.9, green: 0.96, blue: 0.88), title: String(localized: "Every new feature"),
                detail: String(localized: "Everything we add next is included")),
    ]

    var body: some View {
        VStack(spacing: 4) {
            Text("Everything in Premium")
                .font(.rounded(23, .heavy))
                .foregroundStyle(Theme.ink)
            Text("Unlock it all with Lifetime or the free trial")
                .font(.rounded(13, .bold))
                .foregroundStyle(Theme.ink.opacity(0.45))
                .padding(.bottom, 10)

            ForEach(Self.features) { f in
                HStack(spacing: 14) {
                    Text(f.icon)
                        .font(.system(size: 25))
                        .frame(width: 48, height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(f.tint)
                                .shadow(color: .black.opacity(0.06), radius: 0, y: 3)
                        )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.title)
                            .font(.rounded(16, .heavy))
                            .foregroundStyle(Theme.ink)
                        Text(f.detail)
                            .font(.rounded(13, .semibold))
                            .foregroundStyle(Theme.ink.opacity(0.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(Theme.sprint)
                }
                .padding(.vertical, 7)
            }
        }
    }
}

// MARK: - Privacy

/// Short plain-language privacy note, opened from the paywall and Settings.
struct PrivacyNoteView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Your steps and activities stay on your iPhone (and your Apple Watch, if you use one). Cheetah Steps has no account, no ads and no tracking, and doesn't send your health data anywhere.")
                    Text("Apple Health: Cheetah Steps only reads your step count, to fill Pip. You can turn this off any time in the Health app under Sharing › Apps.")
                    Text("Purchases are handled by Apple. We never see your payment details.")
                    Text("Friend invites: if you join with a friend's code, only that short code is saved in Apple's iCloud, so your friend's app can unlock their Jungle. It holds no name, email or health data.")
                    Text("Questions? Write to us at cheetahstepsapp@gmail.com")
                    Link("Read the full privacy policy", destination: URL(string: "https://swagcaillou.github.io/privacy.html")!)
                        .font(.rounded(15, .bold))
                        .foregroundStyle(Theme.sprint)
                }
                .font(.rounded(15, .medium))
                .foregroundStyle(Theme.ink.opacity(0.8))
                .padding(22)
            }
            .navigationTitle("Privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

// MARK: - Opening the paywall from anywhere

extension View {
    /// Shows the paywall full screen. `onUnlocked` runs after a purchase or restore.
    func paywallCover(isPresented: Binding<Bool>, deal: Bool = false, onUnlocked: @escaping () -> Void = {}) -> some View {
        fullScreenCover(isPresented: isPresented) {
            PaywallView(deal: deal,
                        onClose: { isPresented.wrappedValue = false },
                        onUnlocked: {
                            isPresented.wrappedValue = false
                            onUnlocked()
                        })
        }
    }
}

/// Little dark lock circle for locked chips and cards.
struct LockBadge: View {
    var size: CGFloat = 20

    var body: some View {
        IconView(.lock, size: size * 0.74)
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white))
            .overlay(Circle().stroke(Theme.lip, lineWidth: 1))
            .shadow(color: Theme.shadow.opacity(0.2), radius: 3, y: 1.5)
            .accessibilityLabel(Text("Premium"))
    }
}
