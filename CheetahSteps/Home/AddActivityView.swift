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
    /// Typing the amount by hand (Premium).
    @State private var typing = Demo.shot == "polishType"
    @State private var typedText = Demo.shot == "polishType" ? "45" : ""
    @FocusState private var typeFocused: Bool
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
        ZStack {
            content
                .ignoresSafeArea(.keyboard)
            if typing {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .onTapGesture { closeTyping() }
                    .transition(.opacity)
                VStack {
                    Spacer()
                    typeCard
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: typing)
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

    private var content: some View {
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
                    .onTapGesture { startTyping() }
                Text(unitLabel)
                    .font(.rounded(22, .bold))
                    .foregroundStyle(.secondary)
                typeButton
                    .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 12 }
                    .padding(.leading, 4)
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
                HStack(spacing: 8) {
                    IconView(.plus, size: 18)
                    Text("ADD \(kind.verb)")
                }
            }
            .buttonStyle(PillButtonStyle(color: kind.color, textColor: Theme.ink))
            .opacity(overLimit ? 0.4 : 1)
            .padding(.bottom, 30)
        }
    }

    // MARK: Typing the amount (Premium)

    private var typeButton: some View {
        Button { startTyping() } label: {
            Image(systemName: "pencil")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(0.7))
                .frame(width: 34, height: 34)
                .overlay(alignment: .topTrailing) {
                    if !isPremium { LockBadge(size: 17).offset(x: 6, y: -6) }
                }
        }
        .buttonStyle(SoftButtonStyle(shape: Circle()))
        .accessibilityLabel(Text("Type the amount"))
    }

    private var typePrompt: String {
        switch kind.measure {
        case .steps: return String(localized: "How many steps?")
        case .distance: return unit == .miles ? String(localized: "How many miles?") : String(localized: "How many kilometers?")
        case .minutes: return String(localized: "How many minutes?")
        }
    }

    private var maxLabel: String {
        let value = kind.measure == .distance ? maxAmount.formatted() : Int(maxAmount).formatted()
        return "\(value) \(unitLabel)"
    }

    private func startTyping() {
        Haptics.soft()
        guard isPremium else { showPaywall = true; return }
        typedText = ""
        typing = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { typeFocused = true }
    }

    private func closeTyping() {
        typeFocused = false
        typing = false
    }

    /// Reads what was typed (either decimal mark works), keeps it in range, and uses it.
    private func applyTyped() {
        let text = typedText.trimmingCharacters(in: .whitespaces)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let value = formatter.number(from: text)?.doubleValue
            ?? Double(text.replacingOccurrences(of: ",", with: "."))
        guard let value, value > 0 else { Haptics.soft(); closeTyping(); return }
        let snapped = (value / stepSize).rounded() * stepSize
        Haptics.tap()
        withAnimation(.snappy) { amount = min(max(snapped, stepSize), maxAmount) }
        closeTyping()
    }

    private var typeCard: some View {
        VStack(spacing: 12) {
            Text(typePrompt)
                .font(.rounded(19, .heavy))
                .foregroundStyle(Theme.ink)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField(amountLabel, text: $typedText)
                    .font(.rounded(44, .heavy))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(kind.measure == .distance ? .decimalPad : .numberPad)
                    .focused($typeFocused)
                    // Hug the typed number so "45 min" stays centered, and grow as more digits are typed.
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: 44, alignment: .trailing)
                Text(unitLabel)
                    .font(.rounded(20, .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.background))
            Text("Up to \(maxLabel)")
                .font(.rounded(12, .bold))
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button { closeTyping() } label: {
                    Text("Cancel")
                        .font(.rounded(16, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                }
                .buttonStyle(SoftButtonStyle(shape: Capsule()))
                Button { applyTyped() } label: {
                    Text("Done").frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle(color: kind.color, textColor: Theme.ink))
            }
            .padding(.top, 4)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))
        .shadow(color: Theme.shadow.opacity(0.18), radius: 20, y: 8)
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
                            if isLocked(k) { LockBadge(size: 16) }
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
            .background(Capsule().fill(Color.white).shadow(color: Theme.shadow.opacity(0.08), radius: 6, y: 3))
            .padding(.vertical, 6)
        }
    }

    /// Ruler marks beside the bar: every 15 minutes (labels every hour), every mile or km
    /// (labels every 5), or every 1,000 steps (labels every 5,000).
    private var ticks: (minor: Double, major: Double) {
        switch kind.measure {
        case .steps: return (1000, 5000)
        case .distance: return (1, 5)
        case .minutes: return (15, 60)
        }
    }

    private func tickLabel(_ value: Double) -> String {
        switch kind.measure {
        case .steps:
            return Int(value).formatted(.number.notation(.compactName))
        case .distance:
            let length = Measurement(value: value, unit: unit == .miles ? UnitLength.miles : UnitLength.kilometers)
            return length.formatted(.measurement(width: .abbreviated, usage: .asProvided))
        case .minutes:
            return Measurement(value: value / 60, unit: UnitDuration.hours)
                .formatted(.measurement(width: .narrow, usage: .asProvided))
        }
    }

    private var meter: some View {
        let shape = RoundedRectangle(cornerRadius: 54, style: .continuous)
        return GeometryReader { geo in
            let height = geo.size.height
            let level = CGFloat(min(max(amount / maxAmount, 0), 1))
            let fill = height * level
            ZStack {
                // A plain bar: flat top edge, raised and lowered by dragging (never wavy).
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    ZStack(alignment: .top) {
                        LinearGradient(colors: [kind.color.blended(with: .white, 0.2), kind.color],
                                       startPoint: .top, endPoint: .bottom)
                        Rectangle().fill(Color.white.opacity(0.6)).frame(height: 3)
                    }
                    .frame(height: fill)
                }

                Canvas { ctx, size in
                    var value = ticks.minor
                    while value < maxAmount - ticks.minor * 0.25 {
                        let y = size.height * (1 - value / maxAmount)
                        let major = value.truncatingRemainder(dividingBy: ticks.major) < 0.001
                        let length: CGFloat = major ? 16 : 9
                        var line = Path()
                        line.move(to: CGPoint(x: size.width - 14 - length, y: y))
                        line.addLine(to: CGPoint(x: size.width - 14, y: y))
                        ctx.stroke(line, with: .color(Theme.ink.opacity(major ? 0.28 : 0.16)),
                                   style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        if major {
                            ctx.draw(Text(tickLabel(value)).font(.rounded(11, .heavy))
                                        .foregroundColor(Theme.ink.opacity(0.45)),
                                     at: CGPoint(x: size.width - 36, y: y), anchor: .trailing)
                        }
                        value += ticks.minor
                    }
                }
                .allowsHitTesting(false)

                // The activity's symbol: tinted above the fill line, white inside the fill.
                symbol(color: kind.color.blended(with: Theme.ink, 0.3).opacity(0.55))
                symbol(color: .white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .mask(alignment: .bottom) { Rectangle().frame(height: fill) }
            }
            .background(shape.fill(Color.white.shadow(.inner(color: Theme.shadow.opacity(0.14), radius: 8, y: 4))))
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.ink.opacity(0.05), lineWidth: 1.5))
            .overlay(alignment: .top) {
                // The handle rides on the fill line.
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(kind.color.blended(with: Theme.ink, 0.35))
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white).shadow(color: Theme.shadow.opacity(0.2), radius: 5, y: 2))
                    .scaleEffect(isDragging ? 1.15 : 1)
                    .offset(y: min(max(height - fill, 26), height - 26) - 21)
            }
            .animation(.easeOut(duration: 0.12), value: amount)
        }
        .background(shape.fill(Theme.lip).offset(y: 4))
        .shadow(color: Theme.shadow.opacity(0.12), radius: 16, y: 8)
        .scaleEffect(isDragging ? 1.03 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isDragging)
    }

    private func symbol(color: Color) -> some View {
        Image(systemName: kind.symbol)
            .font(.system(size: 88, weight: .bold))
            .foregroundStyle(color)
            .symbolEffect(.bounce, value: kind)
            .allowsHitTesting(false)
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
                            .font(.rounded(15, .heavy))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(SoftButtonStyle(shape: Capsule(),
                                                 fill: selected ? kind.color : .white,
                                                 lip: selected ? kind.color.blended(with: Theme.ink, 0.25) : Theme.lip))
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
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
