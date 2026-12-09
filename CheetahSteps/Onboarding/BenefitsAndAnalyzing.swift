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
                card(title: "When sitting still",
                     items: ["Afternoon energy crash", "Stiff back and neck", "Restless sleep"],
                     good: false, color: Theme.lilac)
                    .rotationEffect(.degrees(shown ? -4 : -12))
                    .offset(x: shown ? 0 : -260, y: 18)
                card(title: "When moving with Pip",
                     items: ["Steady energy all day", "Better mood and focus", "Deeper, easier sleep"],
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

// MARK: - 8. Analyzing

struct AnalyzingView: View {
    var onNext: () -> Void
    @State private var bars: [Double] = [0, 0, 0]

    private let labels = ["Analyzing your activity", "Personalizing your goal", "Stretching with Pip"]
    private let colors = [Theme.sprint, Theme.goldDeep, Theme.runGreen]

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            ZStack {
                DotRingView()
                PipFaceView()
                    .frame(width: 96)
                    .padding(10)
                    .background(Circle().fill(Theme.cream))
            }
            .frame(width: 280, height: 280)

            VStack(spacing: 18) {
                ForEach(0..<3, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(labels[i])
                                .font(.rounded(14, .bold))
                                .foregroundStyle(colors[i])
                            Spacer()
                            if bars[i] >= 1 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(colors[i])
                                    .transition(.scale.combined(with: .opacity))
                            } else {
                                Text("\(Int(bars[i] * 100))%")
                                    .font(.rounded(12, .bold))
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(colors[i].opacity(0.15))
                                Capsule().fill(colors[i]).frame(width: geo.size.width * CGFloat(bars[i]))
                            }
                        }
                        .frame(height: 8)
                    }
                }
            }
            .padding(.horizontal, 44)
            .padding(.top, 40)
            Spacer()
        }
        .background(Theme.background.ignoresSafeArea())
        .task {
            for i in 0..<3 {
                // Count up in small ticks so the percentage label rolls.
                for tick in 1...20 {
                    try? await Task.sleep(for: .milliseconds(55 + i * 10))
                    withAnimation(.linear(duration: 0.06)) { bars[i] = Double(tick) / 20 }
                }
                Haptics.soft()
            }
            try? await Task.sleep(for: .seconds(0.6))
            onNext()
        }
    }
}
