import SwiftUI

/// Full-screen "log an activity" page: a big meter you drag up and down, quick presets,
/// and a big add button. Mirrors the feel of a drink picker, but for steps and distance.
struct AddActivityView: View {
    @State var kind: ActivityKind
    let unit: DistanceUnit
    var allowKindSwitch = true
    /// The day the log belongs to (today unless adding a missed one).
    var date: Date = .now
    /// Steps already added by hand on that day (for the daily limit).
    var alreadyAdded: Int = 0
    /// Amount to start at when editing an existing log.
    var startAmount: Double? = nil
    var onAdd: (ActivityEntry) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var amount: Double = 0
    @State private var dragStartAmount: Double?
    @State private var isDragging = false
    @State private var appeared = false
    @State private var showPaywall = false
    @AppStorage(Keys.isPremium) private var isPremium = false

    /// Free members can only log walking.
    private func isLocked(_ k: ActivityKind) -> Bool { !isPremium && k != .walking }

    // MARK: Amount rules

    private var presets: [Double] {
        switch kind.measure {
        case .steps: return [500, 1000, 2500, 5000, 10000]
        case .distance: return unit == .miles ? [0.5, 1, 2, 3.1, 5] : [1, 2, 3, 5, 10]
        case .minutes: return [10, 20, 30, 45, 60]
        }
    }
    private var maxAmount: Double {
        switch kind.measure {
        case .steps: return 15000
        case .distance: return unit == .miles ? 13.1 : 21.1
        case .minutes: return 180
        }
    }
    private var stepSize: Double {
        switch kind.measure {
        case .steps: return 100
        case .distance: return 0.1
        case .minutes: return 1
        }
    }
    private var defaultAmount: Double {
        switch kind.measure {
        case .steps: return 2500
        case .distance: return unit == .miles ? 1 : 2
        case .minutes: return 30
        }
    }

    private var remainingToday: Int { max(StepMath.dailyManualCap - alreadyAdded, 0) }
    private var amountSteps: Int { StepMath.steps(kind: kind, amount: amount, unit: unit) }
    private var overLimit: Bool { amountSteps > remainingToday }

    private var amountLabel: String {
        kind.measure == .distance ? String(format: "%.1f", amount) : Int(amount).formatted()
    }
    private var unitLabel: String {
        switch kind.measure {
        case .steps: return String(localized: "steps")
        case .distance: return unit.short
        case .minutes: return String(localized: "min")
        }
    }
    /// Whether a drag value deserves a little haptic tick.
    private func isTick(_ value: Double) -> Bool {
        switch kind.measure {
        case .steps: return Int(value) % 1000 == 0
        case .distance: return Int((value * 10).rounded()) % 10 == 0
        case .minutes: return Int(value) % 10 == 0
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if allowKindSwitch { kindSwitcher }
                Spacer()
                CloseButton { dismiss() }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            Spacer(minLength: 10)

            meter
                .frame(width: 220, height: 330)
                .scaleEffect(appeared ? 1 : 0.6)
                .opacity(appeared ? 1 : 0)
                .gesture(dragGesture)

            Text("Drag to adjust")
                .font(.rounded(12, .semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 10)
                .opacity(isDragging ? 0 : 1)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(amountLabel)
                    .font(.rounded(46, .heavy))
                    .contentTransition(.numericText(value: amount))
                Text(unitLabel)
                    .font(.rounded(22, .bold))
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Theme.ink)
            .padding(.top, 8)
            .animation(.snappy, value: amount)

            if kind.measure != .steps {
                Text("≈ \(StepMath.steps(kind: kind, amount: amount, unit: unit).formatted()) steps")
                    .font(.rounded(13, .semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }

            if overLimit {
                Text(remainingToday == 0
                     ? String(localized: "You've reached today's limit of \(StepMath.dailyManualCap.formatted()) added steps")
                     : String(localized: "You can add up to \(remainingToday.formatted()) more steps today"))
                    .font(.rounded(13, .bold))
                    .foregroundStyle(Color(red: 0.85, green: 0.3, blue: 0.25))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                    .padding(.top, 6)
            }

            presetRow.padding(.top, 18)

            Spacer(minLength: 10)

            Button {
                guard amount > 0, !overLimit else { Haptics.soft(); return }
                Haptics.success()
                SoundPlayer.shared.playBoop()
                onAdd(ActivityEntry(kind: kind, amount: amount, unit: unit, date: date))
                dismiss()
            } label: {
                Label("ADD \(kind.verb)", systemImage: "plus")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(PillButtonStyle(color: kind.color, textColor: Theme.ink))
            .opacity(overLimit ? 0.4 : 1)
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            amount = startAmount ?? defaultAmount
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { appeared = true }
        }
        .paywallCover(isPresented: $showPaywall)
        .onChange(of: kind) { _, _ in
            withAnimation(.spring) { amount = defaultAmount }
        }
    }

    // MARK: Pieces

    private var kindSwitcher: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(ActivityKind.allCases) { k in
                    Button {
                        Haptics.soft()
                        if isLocked(k) { showPaywall = true; return }
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { kind = k }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: k.symbol)
                            if kind == k { Text(k.title) }
                            if isLocked(k) {
                                Image(systemName: "lock.fill").font(.system(size: 10, weight: .heavy))
                            }
                        }
                        .font(.rounded(14, .bold))
                        .foregroundStyle(kind == k ? Theme.ink : Theme.ink.opacity(0.55))
                        .padding(.horizontal, kind == k ? 14 : 11)
                        .padding(.vertical, 9)
                        .background {
                            if kind == k { Capsule().fill(k.color) }
                        }
                    }
                    .buttonStyle(SquishStyle())
                }
            }
            .padding(4)
            .background(Capsule().fill(Theme.card))
        }
    }

    private var meter: some View {
        let shape = RoundedRectangle(cornerRadius: 54, style: .continuous)
        return ZStack {
            shape.fill(Theme.card)
            // A plain bar: flat top edge with a handle, raised and lowered by dragging.
            GeometryReader { geo in
                let level = CGFloat(min(max(amount / maxAmount, 0), 1))
                let h = geo.size.height * level
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    ZStack(alignment: .top) {
                        Rectangle().fill(kind.color)
                        Capsule()
                            .fill(.white.opacity(0.9))
                            .frame(width: 70, height: 6)
                            .padding(.top, 8)
                            .opacity(h > 24 ? 1 : 0)
                    }
                    .frame(height: h)
                }
                .animation(.easeOut(duration: 0.12), value: amount)
            }
            .clipShape(shape)

            Image(systemName: kind.symbol)
                .font(.system(size: 96, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
                .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                .symbolEffect(.bounce, value: kind)

            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(kind.color)
                .frame(width: 44, height: 44)
                .background(Circle().fill(.white))
                .offset(y: 110)
                .scaleEffect(isDragging ? 1.15 : 1)
                .opacity(isDragging ? 1 : 0.85)
        }
        .overlay(shape.stroke(Theme.ink.opacity(0.06), lineWidth: 2))
        .scaleEffect(isDragging ? 1.03 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isDragging)
    }

    private var presetRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(presets, id: \.self) { value in
                    let selected = abs(value - amount) < stepSize / 2
                    Button {
                        Haptics.soft()
                        amount = value
                    } label: {
                        Text(presetLabel(value))
                            .font(.rounded(15, .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(selected ? kind.color : Theme.card))
                    }
                    .buttonStyle(SquishStyle())
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private func presetLabel(_ value: Double) -> String {
        switch kind.measure {
        case .steps: return Int(value).formatted()
        case .distance: return String(localized: "\(value.formatted()) \(unit.short)")
        case .minutes: return String(localized: "\(Int(value)) min")
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                if dragStartAmount == nil {
                    dragStartAmount = amount
                    isDragging = true
                }
                let delta = -value.translation.height / 300 * maxAmount
                let raw = (dragStartAmount ?? amount) + delta
                let snapped = (raw / stepSize).rounded() * stepSize
                let clamped = min(max(snapped, stepSize), maxAmount)
                if clamped != amount {
                    amount = clamped
                    if isTick(clamped) {
                        Haptics.soft()
                    }
                }
            }
            .onEnded { _ in
                dragStartAmount = nil
                isDragging = false
            }
    }
}

#Preview {
    AddActivityView(kind: .walking, unit: .miles) { _ in }
}
