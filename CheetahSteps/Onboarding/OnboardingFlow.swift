import SwiftUI

enum OnboardingStep: Int, CaseIterable {
    case splash, welcome, firstSteps, health, reminders, goal, benefits, analyzing, paywall
}

/// Drives the onboarding pages in order, sliding each new page in from the right.
struct OnboardingFlow: View {
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = false
    @State private var step: OnboardingStep = OnboardingFlow.firstStep

    /// The splash, or the page the screenshot robot asked for.
    private static var firstStep: OnboardingStep {
        switch Demo.shot {
        case "welcome": .welcome
        case "firstSteps": .firstSteps
        case "health": .health
        case "reminders": .reminders
        case "goalCalculator": .goal
        case "benefits": .benefits
        case "loading": .analyzing
        default: Demo.shot.hasPrefix("paywall") ? .paywall : .splash
        }
    }

    var body: some View {
        ZStack {
            page(for: step)
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)))
        }
        .animation(.spring(response: 0.55, dampingFraction: 0.86), value: step)
    }

    @ViewBuilder
    private func page(for step: OnboardingStep) -> some View {
        switch step {
        case .splash: SplashView(onNext: next)
        case .welcome: WelcomeView(onNext: next)
        case .firstSteps: FirstStepsView(onNext: next)
        case .health: HealthPermissionView(onNext: next)
        case .reminders: RemindersView(onNext: next)
        case .goal: GoalCalculatorView(onNext: next)
        case .benefits: BenefitsView(onNext: next)
        case .analyzing: AnalyzingView(onNext: next)
        case .paywall: PaywallView(onClose: next, onUnlocked: next)
        }
    }

    private func next() {
        if let following = OnboardingStep(rawValue: step.rawValue + 1) {
            step = following
        } else {
            // The activity logged on the way here was practice: only later ones unlock the Pond.
            UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: Keys.onboardedAt)
            // They have just seen the paywall: Pip's deal comes a few days from now.
            SaleOffer.scheduleNext()
            hasOnboarded = true
        }
    }
}

// MARK: - 1. Splash

/// Pip's face pops in with a springy wobble, then hands off to the welcome page.
struct SplashView: View {
    var onNext: () -> Void
    @State private var popped = false
    @State private var wiggle = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            PipFaceView()
                .frame(width: 130)
                .scaleEffect(popped ? 1 : 0.2)
                .rotationEffect(.degrees(wiggle ? -8 : 8))
                .opacity(popped ? 1 : 0)
        }
        .task {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { popped = true }
            withAnimation(.easeInOut(duration: 0.18).repeatCount(5, autoreverses: true).delay(0.3)) { wiggle = true }
            try? await Task.sleep(for: .seconds(1.6))
            onNext()
        }
    }
}

// MARK: - 2. Welcome

/// Pip fills up in stages, sprints in place, then starts over: a preview of what the app does.
struct WelcomeView: View {
    var onNext: () -> Void
    @State private var stage = 0
    @State private var running = false

    /// Each activity adds its own colored stripe, ending with a full Pip.
    private let demo: [(ActivityKind, Double)] = [(.walking, 0.28), (.running, 0.2), (.cycling, 0.2), (.swimming, 0.17), (.dancing, 0.15)]

    private var segments: [FillSegment] {
        demo.prefix(stage).map { FillSegment(id: $0.0.rawValue, color: $0.0.color, amount: $0.1) }
    }
    private var icon: String { stage == 0 ? "figure.walk" : demo[stage - 1].0.symbol }
    private var iconColor: Color { stage == 0 ? Theme.sprint : demo[stage - 1].0.color }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 30)
            Image(systemName: icon)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(iconColor)
                .contentTransition(.symbolEffect(.replace))
                .frame(height: 40)
            Text("Every step counts")
                .font(.rounded(30, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.top, 10)
            Text("Walk, run, cycle, swim or dance,\nand watch Pip fill up.")
                .font(.rounded(16, .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            PipFillView(segments: segments, isRunning: running)
                .frame(height: 340)
                .padding(.horizontal, 40)
                .padding(.top, 20)

            Spacer()
            InvitePasteBanner()
                .padding(.bottom, 12)
            Button("GET STARTED", action: onNext)
                .buttonStyle(PillButtonStyle())
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .task { await loop() }
    }

    private func loop() async {
        while !Task.isCancelled {
            for i in 1...demo.count {
                try? await Task.sleep(for: .seconds(1.0))
                withAnimation { stage = i }
            }
            try? await Task.sleep(for: .seconds(0.8))
            withAnimation { running = true }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { running = false; stage = 0 }
        }
    }
}

#Preview { OnboardingFlow() }
