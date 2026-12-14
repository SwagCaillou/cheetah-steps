import SwiftUI
import WatchKit

// MARK: Home

/// The main watch screen: today's friend filling up, steps out of the goal, streak and a + button.
struct WatchHomeView: View {
    @Environment(WatchStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var showAdd = false
    @State private var showLocked = false
    @State private var showBadge = false
    @State private var revealColors = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            VStack(spacing: 0) {
                FriendFillView(stripes: store.stripes, friend: store.friend,
                               running: store.runBurst, revealColors: revealColors)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { reveal() }
                Text(store.totalSteps.formatted())
                    .font(.system(.title2, design: .rounded).weight(.heavy))
                    .contentTransition(.numericText())
                    .animation(.easeInOut, value: store.totalSteps)
                Text("of \(store.goal.formatted()) steps · \(store.percent)%")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.bottom, 4)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 2) {
                        Image(systemName: "flame.fill")
                        Text("\(store.streak)")
                    }
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(store.streak > 0 ? WatchTheme.orange : .secondary)
                    .accessibilityLabel("\(store.streak) day streak")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if store.isPremium { showAdd = true } else { showLocked = true }
                    } label: {
                        Image(systemName: store.isPremium ? "plus" : "lock.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .tint(WatchTheme.orange)
                    .accessibilityLabel("Add activity")
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            WatchAddView(startKind: store.demo == "amount" ? .running : nil) { showAdd = false }
        }
        .sheet(isPresented: $showLocked) { WatchLockedView() }
        .sheet(isPresented: $store.showCheer) { WatchCheerView() }
        .sheet(isPresented: $showBadge) { BadgePreviewView() }
        .task {
            switch store.demo {
            case "add", "amount": showAdd = true
            case "badge": showBadge = true
            default: break
            }
            await store.refreshHealth()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.refreshHealth() } }
        }
    }

    /// Tap Pip: real colors for a moment, like on the iPhone.
    private func reveal() {
        WKInterfaceDevice.current().play(.click)
        withAnimation(.easeInOut(duration: 0.3)) { revealColors = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeInOut(duration: 0.3)) { revealColors = false }
        }
    }
}

// MARK: Pip / Terry filling up

/// Grey friend that fills from the bottom with flat colored stripes, one per activity, like a stacked bar.
/// While running (or tapped) it shows the real artwork colors instead, the same as the iPhone.
struct FriendFillView: View {
    var stripes: [FillStripe]
    var friend: String
    var running = false
    var revealColors = false

    private var isTerry: Bool { friend == "terry" }
    private var standingAsset: String { isTerry ? "TerryTop" : "PipSitting" }

    var body: some View {
        ZStack(alignment: .bottom) {
            standing
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(WatchTheme.silhouette)
                .opacity(running || revealColors ? 0 : 1)
            stripeStack
                .mask { standing.resizable().scaledToFit() }
                .opacity(running || revealColors ? 0 : 1)
            standing
                .resizable()
                .scaledToFit()
                .opacity(revealColors && !running ? 1 : 0)
            if running {
                RunFramesView(isTerry: isTerry)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: running)
    }

    private var standing: Image { Image(standingAsset) }

    /// Each stripe is a bar from the bottom up to its own top edge; lower stripes paint over higher ones.
    private var stripeStack: some View {
        let total = stripes.reduce(0) { $0 + max($1.amount, 0) }
        let scale = total > 1 ? 1 / total : 1        // past 100%: shrink to fit
        var tops: [Double] = []
        var sum = 0.0
        for stripe in stripes {
            sum += max(stripe.amount, 0) * scale
            tops.append(sum)
        }
        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                ForEach(Array(stripes.enumerated().reversed()), id: \.element.id) { index, stripe in
                    Rectangle()
                        .fill(stripe.kind.color)
                        .frame(height: geo.size.height * mapped(tops[index]))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
        }
        .animation(.easeInOut(duration: 0.9), value: stripes)
    }

    /// Pip's art doesn't touch the very top and bottom of its picture, so map progress onto the body.
    private func mapped(_ p: Double) -> Double {
        if p <= 0.0005 { return 0 }
        if p >= 0.999 { return 1 }
        return isTerry ? p : 0.03 + p * 0.94
    }
}

/// Pip galloping (or Terry walking) in place, from the same video frames as the iPhone.
struct RunFramesView: View {
    var isTerry: Bool

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let name = isTerry ? "TerryWalk\(Int(t * 18) % 22)" : "PipRun\(Int(t * 16) % 8)"
            Image(name)
                .resizable()
                .scaledToFit()
        }
    }
}

// MARK: Quick add

/// Pick an activity, then set the amount with the Digital Crown.
struct WatchAddView: View {
    var startKind: ActivityKind?
    var onDone: () -> Void
    @State private var path: [ActivityKind] = []

    var body: some View {
        NavigationStack(path: $path) {
            List(ActivityKind.allCases) { kind in
                NavigationLink(value: kind) {
                    HStack(spacing: 10) {
                        Image(systemName: kind.symbol)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.black.opacity(0.75))
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(kind.color))
                        Text(kind.title)
                            .font(.system(.body, design: .rounded).weight(.semibold))
                    }
                }
            }
            .navigationTitle("Add")
            .navigationDestination(for: ActivityKind.self) { kind in
                WatchAmountView(kind: kind, onDone: onDone)
            }
        }
        .onAppear { if let startKind, path.isEmpty { path = [startKind] } }
    }
}

struct WatchAmountView: View {
    @Environment(WatchStore.self) private var store
    var kind: ActivityKind
    var onDone: () -> Void

    @State private var amount: Double = 0
    @FocusState private var crownFocused: Bool

    private var isDistance: Bool { kind.measure == .distance }
    private var range: ClosedRange<Double> { isDistance ? 0.1...26.2 : 1...240 }
    private var stepSize: Double { isDistance ? 0.1 : 1 }
    private var defaultAmount: Double { isDistance ? (store.unit == .miles ? 1.0 : 2.0) : 30 }
    private var steps: Int { StepMath.steps(kind: kind, amount: amount, unit: store.unit) }
    private var overLimit: Bool { steps > store.manualStepsLeft }
    private var unitText: String { isDistance ? store.unit.short : String(localized: "min") }
    private var amountText: String { isDistance ? String(format: "%.1f", amount) : "\(Int(amount))" }

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(amountText)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .contentTransition(.numericText())
                Text(unitText)
                    .font(.system(.title3, design: .rounded).weight(.bold))
            }
            .focusable()
            .focused($crownFocused)
            .digitalCrownRotation($amount, from: range.lowerBound, through: range.upperBound, by: stepSize,
                                  sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)

            // A plain bar, no liquid motion.
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.15))
                    Capsule().fill(kind.color)
                        .frame(width: geo.size.width * (amount - range.lowerBound) / (range.upperBound - range.lowerBound))
                }
            }
            .frame(height: 8)
            .padding(.horizontal, 8)

            Text(overLimit ? String(localized: "Daily limit reached") : String(localized: "≈ \(steps.formatted()) steps"))
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .foregroundStyle(overLimit ? .red : .secondary)

            HStack(spacing: 6) {
                stepButton("minus") { amount = max(range.lowerBound, (amount - stepSize * (isDistance ? 5 : 5)).rounded(to: stepSize)) }
                Button {
                    store.add(kind: kind, amount: amount)
                    onDone()
                } label: {
                    Text("Add").font(.system(.headline, design: .rounded).weight(.heavy))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(kind.color)
                .foregroundStyle(.black)
                .disabled(overLimit || amount <= 0)
                stepButton("plus") { amount = min(range.upperBound, (amount + stepSize * (isDistance ? 5 : 5)).rounded(to: stepSize)) }
            }
        }
        .navigationTitle(kind.title)
        .onAppear {
            if amount == 0 { amount = defaultAmount }
            crownFocused = true
        }
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 14, weight: .bold))
        }
        .frame(width: 34)
        .accessibilityLabel(symbol == "plus" ? String(localized: "More") : String(localized: "Less"))
    }
}

private extension Double {
    func rounded(to step: Double) -> Double { (self / step).rounded() * step }
}

// MARK: Goal cheer

/// Shown once a day when the goal is reached: Pip in full color, confetti and a happy wrist tap.
struct WatchCheerView: View {
    @Environment(WatchStore.self) private var store
    @State private var hop = false

    var body: some View {
        ZStack {
            WatchConfetti()
            VStack(spacing: 4) {
                Image(store.friend == "terry" ? "TerryTop" : "PipSitting")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 105)
                    .offset(y: hop ? -8 : 0)
                    .animation(.easeOut(duration: 0.3).repeatCount(5, autoreverses: true), value: hop)
                Text("Goal reached!")
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundStyle(WatchTheme.orange)
                Text("\(store.totalSteps.formatted()) steps · \(store.percent)%")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear { hop = true }
    }
}

/// Little colored dots drifting down, in the activity colors.
struct WatchConfetti: View {
    private let pieces: [(x: Double, speed: Double, size: Double, color: Color, delay: Double)] = (0..<22).map { i in
        let colors = ActivityKind.allCases.map(\.color) + [WatchTheme.orange]
        let r = Double((i * 37) % 100) / 100
        return (x: Double((i * 53) % 100) / 100, speed: 0.12 + r * 0.12, size: 4 + r * 4,
                color: colors[i % colors.count], delay: Double((i * 17) % 100) / 100)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for p in pieces {
                    let y = ((t * p.speed + p.delay).truncatingRemainder(dividingBy: 1)) * (size.height + 20) - 10
                    let x = p.x * size.width + sin(t * 2 + p.delay * 6) * 6
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: p.size, height: p.size)), with: .color(p.color))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: Premium lock

struct WatchLockedView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Image("PipFace").resizable().scaledToFit().frame(height: 54)
                Text("Premium")
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundStyle(WatchTheme.orange)
                Text("Adding activities from your wrist, the watch face badge and the goal cheer are part of Premium. Unlock it in Cheetah Steps on your iPhone.")
                    .font(.system(.footnote, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: Badge preview (screenshot mode only)

/// Shows the watch face badges large, so the build robot can take a picture of them.
struct BadgePreviewView: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        VStack(spacing: 14) {
            BadgeRingView(progress: store.progress, friend: store.friend, locked: !store.isPremium)
                .frame(width: 64, height: 64)
            BadgeWideView(steps: store.totalSteps, goal: store.goal, friend: store.friend, locked: !store.isPremium)
                .padding(.horizontal, 6)
        }
    }
}
