import SwiftUI

enum OnboardingStep: Int, CaseIterable {
    case splash, welcome, firstSteps, health, reminders, goal, benefits, analyzing, paywall
}

/// Drives the onboarding pages in order, sliding each new page in from the right.
struct OnboardingFlow: View {
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = false
    @State private var step: OnboardingStep = .splash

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
        case .paywall: PaywallView(onNext: next)
        }
    }

    private func next() {
        if let following = OnboardingStep(rawValue: step.rawValue + 1) {
            step = following
        } else {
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
    @State private var progress = 0.0
    @State private var running = false
    @State private var iconIndex = 0

    private let icons = ["figure.walk", "figure.run", "shoeprints.fill", "flame.fill"]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 30)
            Image(systemName: icons[iconIndex])
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Theme.sprint)
                .contentTransition(.symbolEffect(.replace))
                .frame(height: 40)
            Text("Every step counts")
                .font(.rounded(30, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.top, 10)
            Text("Walk, run and watch Pip fill up.")
                .font(.rounded(16, .medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            PipFillView(progress: progress, isRunning: running)
                .frame(height: 340)
                .padding(.horizontal, 40)
                .padding(.top, 20)

            Spacer()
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
            for (i, level) in [0.3, 0.62, 1.0].enumerated() {
                try? await Task.sleep(for: .seconds(1.1))
                withAnimation { progress = level; iconIndex = i + 1 }
            }
            try? await Task.sleep(for: .seconds(0.8))
            withAnimation { running = true }
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation { running = false; progress = 0; iconIndex = 0 }
        }
    }
}

#Preview { OnboardingFlow() }
