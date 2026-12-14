import SwiftUI

// MARK: - 7. Benefits

struct BenefitsView: View {
    var onNext: () -> Void
    @State private var shown = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Feel your best\nevery day")
                .font(.rounded(30, .heavy))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink)
                .padding(.top, 40)

            HStack(alignment: .top, spacing: -14) {
                card(title: String(localized: "When sitting still"),
                     items: [String(localized: "Afternoon energy crash"), String(localized: "Stiff back and neck"), String(localized: "Restless sleep")],
                     good: false, color: Theme.lilac)
                    .rotationEffect(.degrees(shown ? -4 : -12))
                    .offset(x: shown ? 0 : -260, y: 18)
                card(title: String(localized: "When moving with Pip"),
                     items: [String(localized: "Steady energy all day"), String(localized: "Better mood and focus"), String(localized: "Deeper, easier sleep")],
                     good: true, color: Theme.sprint)
                    .rotationEffect(.degrees(shown ? 3 : 12))
                    .offset(x: shown ? 0 : 260)
                    .zIndex(1)
            }
            .padding(.horizontal, 18)
            .padding(.top, 30)

            Spacer()

            Button("Let's move!", action: onNext)
                .buttonStyle(PillButtonStyle())
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.72).delay(0.15)) { shown = true }
        }
    }

    private func card(title: String, items: [String], good: Bool, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.rounded(18, .heavy))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: good ? "checkmark.circle.fill" : "xmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(good ? Color.white : Color.white.opacity(0.7))
                        .padding(.top, 2)
                    Text(item)
                        .font(.rounded(13, .semibold))
                        .foregroundStyle(.white.opacity(0.95))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Group {
                if good {
                    PipRunnerView(speed: 2.4)
                } else {
                    PipSittingView(palette: .silhouette(.white.opacity(0.55)))
                }
            }
            .frame(height: 110)
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .frame(width: 172, height: 330)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(color))
        .shadow(color: color.opacity(0.35), radius: 14, y: 8)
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
