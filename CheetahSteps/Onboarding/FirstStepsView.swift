import SwiftUI
import SwiftData

/// "Log your first steps": tap the shoe, pick units, add a walk, and Pip sprints and fills.
struct FirstStepsView: View {
    var onNext: () -> Void
    @Environment(\.modelContext) private var context
    @AppStorage(Keys.distanceUnit) private var unitRaw = DistanceUnit.miles.rawValue
    @AppStorage(Keys.dailyGoal) private var goal = GoalCalculator.commonGoal

    @State private var progress = 0.0
    @State private var showUnits = false
    @State private var showAdd = false
    @State private var runBurst = false
    @State private var logged: ActivityEntry?
    @State private var pulse = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    CornerTextButton(title: String(localized: "SKIP"), action: onNext)
                }
                .padding(.horizontal, 12)

                Text(logged == nil ? String(localized: "Log your first steps") : String(localized: "Nice one!"))
                    .font(.rounded(28, .heavy))
                    .foregroundStyle(Theme.ink)
                    // Two lines in longer languages, such as German.
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .contentTransition(.opacity)
                if let logged {
                    Text("\(logged.amountText) — Pip is \(Int(progress * 100))% full")
                        .font(.rounded(15, .semibold))
                        .foregroundStyle(Theme.sprint)
                        .padding(.top, 4)
                        .transition(.opacity)
                }

                PipFillView(progress: progress, isRunning: runBurst)
                    .frame(height: 360)
                    .padding(.horizontal, 40)
                    .padding(.top, 24)

                Spacer()

                if logged == nil {
                    Button {
                        Haptics.tap()
                        showUnits = true
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .stroke(Theme.sprint.opacity(0.35), lineWidth: 3)
                                    .scaleEffect(pulse ? 1.45 : 1)
                                    .opacity(pulse ? 0 : 1)
                                Circle().fill(Theme.sprint)
                                Image(systemName: "figure.walk")
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 64, height: 64)
                            Text("TAP TO LOG")
                                .font(.rounded(10, .heavy))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(SquishStyle())
                    .padding(.bottom, 30)
                } else {
                    Button("CONTINUE", action: onNext)
                        .buttonStyle(PillButtonStyle())
                        .padding(.bottom, 30)
                        .popIn(delay: 1.4)
                }
            }
            .background(Theme.background.ignoresSafeArea())

        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.3).repeatForever(autoreverses: false)) { pulse = true }
        }
        .sheet(isPresented: $showUnits) {
            UnitSheet { unit in
                unitRaw = unit.rawValue
                showUnits = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { showAdd = true }
            }
        }
        .fullScreenCover(isPresented: $showAdd) {
            AddActivityView(kind: .walking, unit: DistanceUnit(rawValue: unitRaw) ?? .miles) { entry in
                context.insert(entry)
                logged = entry
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { runBurst = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { runBurst = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    progress = min(Double(entry.steps) / Double(max(goal, 1)), 1)
                }
            }
        }
    }
}

/// "Choose your units" bottom sheet.
struct UnitSheet: View {
    /// The unit picked now, shown with a tick (left out in onboarding).
    var current: DistanceUnit? = nil
    var onPick: (DistanceUnit) -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("Choose your units")
                .font(.rounded(22, .heavy))
                .foregroundStyle(Theme.ink)
            Text("Used for runs. Walks are always counted in steps.")
                .font(.rounded(14, .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ForEach(Array(DistanceUnit.allCases.enumerated()), id: \.element) { index, unit in
                Button {
                    Haptics.soft()
                    onPick(unit)
                } label: {
                    HStack(spacing: 8) {
                        if unit == current {
                            Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy))
                        }
                        Text(unit.title)
                    }
                        .font(.rounded(16, .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 220)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Theme.sprint))
                }
                .buttonStyle(SquishStyle())
                .popIn(delay: 0.1 + Double(index) * 0.07)
            }
        }
        .padding(28)
        .presentationDetents([.height(300)])
        .presentationCornerRadius(34)
    }
}
