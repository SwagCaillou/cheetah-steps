import SwiftUI

/// Savanna-orange goal calculator. The big number rolls as each answer is picked,
/// Pip gallops across the top, and paw prints drift up the background.
struct GoalCalculatorView: View {
    var onNext: () -> Void
    @AppStorage(Keys.dailyGoal) private var savedGoal = GoalCalculator.commonGoal
    @AppStorage(Keys.ageGroup) private var ageRaw = ""
    @AppStorage(Keys.activityLevel) private var activityRaw = ""
    @AppStorage(Keys.mainFocus) private var focusRaw = ""

    @State private var goal = GoalCalculator.commonGoal
    @State private var sheet: Sheet?
    @State private var customGoal: Int?
    @State private var appeared = false

    enum Sheet: String, Identifiable {
        case age, activity, focus, custom
        var id: String { rawValue }
    }

    private var age: AgeGroup? { AgeGroup(rawValue: ageRaw) }
    private var activity: ActivityLevel? { ActivityLevel(rawValue: activityRaw) }
    private var focus: MainFocus? { MainFocus(rawValue: focusRaw) }
    private var isPersonalized: Bool { age != nil || activity != nil || focus != nil || customGoal != nil }
    private var isComplete: Bool { (age != nil && activity != nil && focus != nil) || customGoal != nil }

    var body: some View {
        ZStack {
            Theme.savanna.ignoresSafeArea()
            PawDriftBackground().ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if isComplete {
                        Button("DONE") { finish() }
                            .font(.rounded(12, .heavy))
                            .foregroundStyle(Theme.savannaBottom)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(.white))
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        CornerTextButton(title: String(localized: "SKIP"), color: .white.opacity(0.85)) { finish() }
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 44)

                GallopingPipBand()
                    .frame(height: 90)

                VStack(spacing: 4) {
                    Label(isPersonalized ? String(localized: "Recommended goal") : String(localized: "Common goal"), systemImage: "info.circle")
                        .labelStyle(TrailingIconLabelStyle())
                        .font(.rounded(13, .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .contentTransition(.opacity)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(goal.formatted())
                            .font(.rounded(64, .heavy))
                            .contentTransition(.numericText(value: Double(goal)))
                        Text("steps").font(.rounded(22, .bold))
                    }
                    .foregroundStyle(.white)
                    Text(isPersonalized ? String(localized: "Your daily step goal") : String(localized: "Calculate your goal"))
                        .font(.rounded(17, .bold))
                        .foregroundStyle(.white.opacity(0.95))
                        .contentTransition(.opacity)
                }
                .padding(.top, 10)
                .scaleEffect(appeared ? 1 : 0.8)
                .opacity(appeared ? 1 : 0)

                VStack(spacing: 12) {
                    row(title: age?.title ?? String(localized: "Age"), symbol: age?.symbol ?? "birthday.cake", filled: age != nil) { sheet = .age }
                        .popIn(delay: 0.15)
                    row(title: activity?.title ?? String(localized: "Daily activity"), symbol: activity?.symbol ?? "figure.walk", filled: activity != nil) { sheet = .activity }
                        .popIn(delay: 0.22)
                    row(title: focus?.title ?? String(localized: "Main focus"), symbol: focus?.symbol ?? "target", filled: focus != nil) { sheet = .focus }
                        .popIn(delay: 0.29)
                }
                .padding(.horizontal, 44)
                .padding(.top, 30)

                Button {
                    sheet = .custom
                } label: {
                    Text("CUSTOM GOAL")
                        .font(.rounded(12, .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.top, 18)

                Spacer()
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: goal)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isComplete)
        .onAppear {
            recalc()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.1)) { appeared = true }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .age:
                ChoiceSheet<AgeGroup>(title: String(localized: "Age"), selected: age) { ageRaw = $0.rawValue; picked() }
            case .activity:
                ChoiceSheet<ActivityLevel>(title: String(localized: "Daily activity"), selected: activity) { activityRaw = $0.rawValue; picked() }
            case .focus:
                ChoiceSheet<MainFocus>(title: String(localized: "Main focus"), selected: focus) { focusRaw = $0.rawValue; picked() }
            case .custom:
                CustomGoalSheet(initial: goal) { value in
                    customGoal = value
                    goal = value
                    Haptics.success()
                }
            }
        }
    }

    private func row(title: String, symbol: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.rounded(16, .bold))
                    .foregroundStyle(.white.opacity(filled ? 1 : 0.8))
                Spacer()
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 15)
            .background(Capsule().fill(.white.opacity(filled ? 0.3 : 0.16)))
        }
        .buttonStyle(SquishStyle())
    }

    private func picked() {
        customGoal = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            recalc()
            Haptics.success()
        }
    }

    private func recalc() {
        goal = customGoal ?? GoalCalculator.recommended(age: age, activity: activity, focus: focus)
    }

    private func finish() {
        savedGoal = goal
        onNext()
    }
}

/// Pip gallops across the band, loops back in from the left.
private struct GallopingPipBand: View {
    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let span = Double(geo.size.width) + 260
                let x = (t * 95).truncatingRemainder(dividingBy: span) - 130
                PipRunnerView(speed: 2.4)
                    .frame(width: 130)
                    .position(x: x, y: geo.size.height / 2 + CGFloat(sin(t * 2)) * 4)
            }
        }
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}

/// Stepper sheet for typing in your own goal.
private struct CustomGoalSheet: View {
    var initial: Int
    var onSave: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var value = 8000

    var body: some View {
        VStack(spacing: 18) {
            HStack { Spacer(); CloseButton { dismiss() } }
            Text("Custom goal").font(.rounded(22, .heavy)).foregroundStyle(Theme.ink)
            HStack(spacing: 22) {
                stepButton("minus") { value = max(1000, value - 500) }
                Text(value.formatted())
                    .font(.rounded(44, .heavy))
                    .foregroundStyle(Theme.sprint)
                    .contentTransition(.numericText(value: Double(value)))
                    .frame(minWidth: 150)
                stepButton("plus") { value = min(40000, value + 500) }
            }
            .animation(.snappy, value: value)
            Text("steps a day").font(.rounded(15, .semibold)).foregroundStyle(.secondary)
            Button("DONE") {
                onSave(value)
                dismiss()
            }
            .buttonStyle(PillButtonStyle())
            Spacer(minLength: 0)
        }
        .padding(20)
        .onAppear { value = initial }
        .presentationDetents([.height(340)])
        .presentationCornerRadius(34)
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.soft()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Theme.card))
        }
        .buttonStyle(SquishStyle())
    }
}
