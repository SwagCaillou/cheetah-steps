import SwiftUI

// MARK: - 7. Your day with Pip

/// Why moving is worth it: Pip runs from sunrise to moonrise, with one good reason to move for each
/// part of the day. The sun, the moon and the three cards light up one after another.
struct BenefitsView: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Parts of the day that are lit: 1 = morning, 2 = afternoon too, 3 = and evening.
    @State private var lit = 0
    @State private var path: CGFloat = 0
    @State private var pipIn = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Move a little,\nall day long")
                .font(.rounded(30, .heavy))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.top, 40)
            Text("Short walks add up to a better day")
                .font(.rounded(15, .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.ink.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 30)
                .padding(.top, 8)

            DayScene(lit: lit, path: path, pipIn: pipIn)
                .frame(minHeight: 150, maxHeight: 262)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: Theme.shadow.opacity(0.14), radius: 12, y: 8)
                .padding(.horizontal, 20)
                .padding(.top, 22)
                .layoutPriority(1)   // full size when there's room, a little shorter on small iPhones

            HStack(alignment: .top, spacing: 11) {
                part(1, symbol: "sunrise.fill", ink: Color(red: 0.70, green: 0.38, blue: 0.04), circle: Color(red: 1.0, green: 0.84, blue: 0.60),
                     fill: Color(red: 1.0, green: 0.94, blue: 0.85), name: String(localized: "Morning"), reason: String(localized: "Wake up your body"))
                part(2, symbol: "sun.max.fill", ink: Color(red: 0.11, green: 0.42, blue: 0.61), circle: Color(red: 0.75, green: 0.88, blue: 0.95),
                     fill: Color(red: 0.89, green: 0.95, blue: 0.98), name: String(localized: "Afternoon"), reason: String(localized: "Beat the slump"))
                part(3, symbol: "moon.fill", ink: Color(red: 0.36, green: 0.33, blue: 0.69), circle: Color(red: 0.82, green: 0.80, blue: 0.95),
                     fill: Color(red: 0.93, green: 0.91, blue: 0.98), name: String(localized: "Evening"), reason: String(localized: "Sleep more soundly"))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer(minLength: 14)

            Button("Let's move!", action: onNext)
                .buttonStyle(PillButtonStyle())
                .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .task { await play() }
    }

    private func part(_ number: Int, symbol: String, ink: Color, circle: Color, fill: Color, name: String, reason: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(ink)
                .frame(width: 44, height: 44)
                .background(Circle().fill(circle))
                .padding(.bottom, 6)
            Text(name)
                .font(.rounded(15, .black))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(reason)
                .font(.rounded(12.5, .bold))
                .foregroundStyle(Theme.ink.opacity(0.6))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 7)
        .padding(.top, 14)
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(fill))
        .scaleEffect(lit >= number ? 1 : 0.8)
        .opacity(lit >= number ? 1 : 0)
        .offset(y: lit >= number ? 0 : 14)
    }

    /// Pip runs in, then each part of the day lights up as the sun moves along its path.
    private func play() async {
        guard !reduceMotion, !Demo.isOn else {
            lit = 3
            path = 1
            pipIn = true
            return
        }
        withAnimation(.easeOut(duration: 1.3)) { pipIn = true }
        for next in 1...3 {
            try? await Task.sleep(for: .milliseconds(next == 1 ? 250 : 700))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { lit = next }
            Haptics.soft()
            if next < 3 {
                withAnimation(.easeInOut(duration: 0.75).delay(0.1)) { path = CGFloat(next) / 2 }
            }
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
