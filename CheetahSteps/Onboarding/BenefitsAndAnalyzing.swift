import SwiftUI

// MARK: - 7. Move a little, all day long

/// Why moving is worth it: Pip runs in under the title, and the paw prints left behind lead down past
/// three good reasons to move.
struct BenefitsView: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    private var animated: Bool { !reduceMotion && !Demo.isOn }

    private var stops: [TrailStop] {
        [TrailStop(symbol: "sun.max.fill", color: ActivityKind.walking.color, ink: Color(red: 0.54, green: 0.29, blue: 0.04),
                   title: String(localized: "More energy"), text: String(localized: "A brisk walk beats the afternoon slump")),
         TrailStop(symbol: "face.smiling", color: ActivityKind.running.color, ink: Color(red: 0.14, green: 0.36, blue: 0.18),
                   title: String(localized: "A brighter mood"), text: String(localized: "Moving more can lift how you feel")),
         TrailStop(symbol: "moon.stars.fill", color: ActivityKind.cycling.color, ink: Color(red: 0.12, green: 0.31, blue: 0.47),
                   title: String(localized: "Deeper sleep"), text: String(localized: "Active days help you sleep more soundly"))]
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Move a little,\nall day long")
                .font(.rounded(30, .heavy))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.top, 32)
            Text("Short walks add up to a better day")
                .font(.rounded(15, .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 30)
                .padding(.top, 6)

            PawTrail(stops: stops, shown: shown, animated: animated)
                .frame(minHeight: 330, maxHeight: 560)
                .padding(.top, 10)
                .layoutPriority(1)   // full size when there's room, a little tighter on small iPhones

            Spacer(minLength: 10)

            Button("Let's move!", action: onNext)
                .buttonStyle(PillButtonStyle())
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .task { await play() }
    }

    /// Pip runs in, the trail appears behind, and each stop pops in with a soft tap.
    private func play() async {
        guard !shown else { return }
        shown = true
        guard animated else { return }
        var waited = 0.0
        for delay in PawTrail.stopDelays {
            try? await Task.sleep(for: .seconds(delay - waited))
            waited = delay
            if Task.isCancelled { return }
            Haptics.soft()
        }
    }
}

// MARK: - 8. Getting Pip ready

/// Short "loading" moment before the paywall: Pip jogs in place, paw prints appear along
/// the ground one by one, and a three-item list ticks off. No percentages, no ring.
struct AnalyzingView: View {
    var onNext: () -> Void
    @State private var paws = 0
    @State private var done = 0

    private let steps = [String(localized: "Counting your steps"), String(localized: "Setting your daily goal"), String(localized: "Warming up Pip")]
    private let pawCount = 7

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            Text("Getting Pip ready")
                .font(.rounded(28, .heavy))
                .foregroundStyle(Theme.ink)

            PipRunnerView(speed: 2.4)
                .frame(height: 210)
                .padding(.top, 34)

            // Ground line with paw prints appearing left to right.
            VStack(spacing: 14) {
                Capsule().fill(Theme.goldDeep.opacity(0.25)).frame(height: 4)
                HStack {
                    ForEach(0..<pawCount, id: \.self) { i in
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.spot)
                            .rotationEffect(.degrees(i.isMultiple(of: 2) ? -18 : 18))
                            .offset(y: i.isMultiple(of: 2) ? -4 : 4)
                            .opacity(i < paws ? 1 : 0.12)
                            .scaleEffect(i < paws ? 1 : 0.7)
                        if i < pawCount - 1 { Spacer(minLength: 0) }
                    }
                }
                .padding(.horizontal, 12)
            }
            .padding(.horizontal, 30)

            VStack(alignment: .leading, spacing: 16) {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(i < done ? Theme.sprint : (i == done ? Theme.gold : Theme.silhouette))
                            if i < done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundStyle(.white)
                                    .transition(.scale.combined(with: .opacity))
                            } else if i == done {
                                Circle().fill(Theme.ink).frame(width: 6, height: 6)
                            }
                        }
                        .frame(width: 28, height: 28)
                        Text(steps[i])
                            .font(.rounded(17, .bold))
                            .foregroundStyle(i <= done ? Theme.ink : Theme.ink.opacity(0.3))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 48)
            .padding(.top, 40)

            Spacer()
        }
        .background(
            LinearGradient(colors: [Theme.background, Theme.background, Theme.cream], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .task {
            if Demo.shot == "loading" {
                paws = 4; done = 1
                return
            }
            // About 3 seconds: a paw print every ~0.38s, a list item every third paw print.
            for i in 1...pawCount {
                try? await Task.sleep(for: .milliseconds(380))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { paws = i }
                Haptics.soft()
                if i == 2 || i == 4 || i == 7 {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { done += 1 }
                }
            }
            try? await Task.sleep(for: .seconds(0.6))
            onNext()
        }
    }
}
