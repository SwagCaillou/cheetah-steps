import SwiftUI

/// PLACEHOLDER paywall: layout and motion only. No StoreKit yet, and the prices are guesses.
/// "Start" just finishes onboarding.
struct PaywallView: View {
    var onNext: () -> Void

    enum Plan { case lifetime, trial }
    @State private var plan: Plan = .trial
    @State private var featureIndex = 0

    private let features: [(String, String)] = [
        ("figure.run", "Track walks and runs"),
        ("flame.fill", "Streaks and weekly stats"),
        ("pawprint.fill", "Unlock Pip's friends"),
        ("bell.badge.fill", "Smart move reminders"),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    CloseButton(action: onNext)
                }
                .padding(.horizontal, 20)

                ZStack {
                    Circle().fill(Theme.gold.opacity(0.25)).frame(width: 190)
                    PipRunnerView(speed: 2.2).frame(width: 200)
                }
                .frame(height: 150)

                Label(features[featureIndex].1, systemImage: features[featureIndex].0)
                    .font(.rounded(14, .bold))
                    .foregroundStyle(Theme.runGreen)
                    .id(featureIndex)
                    .transition(.push(from: .bottom))

                Text("Join Pip's pack!")
                    .font(.rounded(26, .heavy))
                    .foregroundStyle(Theme.ink)

                planCard(.lifetime, title: "Lifetime, pay once",
                         detail: "$19.99 · no subscription", badge: "BEST VALUE")
                planCard(.trial, title: "$0.00 due today",
                         detail: "3 days free, then $14.99 a year",
                         bullets: ["No payment until your trial ends", "We'll remind you before it ends", "Cancel any time"])

                Button(plan == .trial ? "Start my free trial" : "Continue", action: onNext)
                    .buttonStyle(PillButtonStyle())
                    .padding(.top, 8)
                    .contentTransition(.opacity)

                Button("Restore purchases") {}
                    .font(.rounded(12, .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 30)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: plan)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                    featureIndex = (featureIndex + 1) % features.count
                }
            }
        }
    }

    private func planCard(_ p: Plan, title: String, detail: String, badge: String? = nil, bullets: [String] = []) -> some View {
        let selected = plan == p
        return Button {
            Haptics.soft()
            plan = p
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.rounded(17, .heavy))
                    Spacer()
                    if let badge {
                        Text(badge)
                            .font(.rounded(10, .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Theme.sprint))
                    }
                }
                Text(detail).font(.rounded(13, .semibold)).opacity(0.85)
                if selected {
                    ForEach(bullets, id: \.self) { b in
                        Label(b, systemImage: "checkmark")
                            .font(.rounded(12, .semibold))
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
            .foregroundStyle(selected ? .white : Theme.ink)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(selected ? Theme.sprint : Theme.card))
            .overlay(alignment: .topLeading) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? .white : Theme.ink.opacity(0.3))
                    .background(Circle().fill(selected ? Theme.sprint : Theme.background))
                    .offset(x: -6, y: -6)
            }
        }
        .buttonStyle(SquishStyle())
        .padding(.horizontal, 24)
    }
}
