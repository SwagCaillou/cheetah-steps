import SwiftUI

/// Full-screen "log an activity" page: a big meter you drag up and down, quick presets,
/// and a big add button. Mirrors the feel of a drink picker, but for steps and distance.
struct AddActivityView: View {
    @State var kind: ActivityKind
    let unit: DistanceUnit
    var allowKindSwitch = true
    var onAdd: (ActivityEntry) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var amount: Double = 0
    @State private var dragStartAmount: Double?
    @State private var isDragging = false
    @State private var appeared = false

    // MARK: Amount rules

    private var presets: [Double] {
        switch kind {
        case .walking: return [500, 1000, 2500, 5000, 10000]
        case .running: return unit == .miles ? [0.5, 1, 2, 3.1, 5] : [1, 2, 3, 5, 10]
        }
    }
    private var maxAmount: Double {
        kind == .walking ? 15000 : (unit == .miles ? 13.1 : 21.1)
    }
    private var stepSize: Double { kind == .walking ? 100 : 0.1 }
    private var defaultAmount: Double { kind == .walking ? 2500 : (unit == .miles ? 1 : 2) }

    private var amountLabel: String {
        kind == .walking ? Int(amount).formatted() : String(format: "%.1f", amount)
    }
    private var unitLabel: String { kind == .walking ? "steps" : unit.short }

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

            if kind == .running {
                Text("≈ \(StepMath.steps(running: amount, unit: unit).formatted()) steps for Pip")
                    .font(.rounded(13, .semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }

            presetRow.padding(.top, 18)

            Spacer(minLength: 10)

            Button {
                guard amount > 0 else { return }
                Haptics.success()
                onAdd(ActivityEntry(kind: kind, amount: amount, unit: unit))
                dismiss()
            } label: {
                Label("ADD \(kind.verb)", systemImage: "plus")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(PillButtonStyle(color: kind.color))
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            amount = defaultAmount
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { appeared = true }
        }
        .onChange(of: kind) { _, _ in
            withAnimation(.spring) { amount = defaultAmount }
        }
    }

    // MARK: Pieces

    private var kindSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(ActivityKind.allCases) { k in
                Button {
                    Haptics.soft()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { kind = k }
                } label: {
                    Label(k.title, systemImage: k.symbol)
                        .font(.rounded(14, .bold))
                        .foregroundStyle(kind == k ? .white : Theme.ink.opacity(0.6))
                        .padding(.horizontal, 14)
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

    private var meter: some View {
        let shape = RoundedRectangle(cornerRadius: 54, style: .continuous)
        return ZStack {
            shape.fill(Theme.card)
            TimelineView(.animation) { timeline in
                WaveShape(level: amount / maxAmount, phase: timeline.date.timeIntervalSinceReferenceDate * 3,
                          amplitude: 7)
                    .fill(LinearGradient(colors: [kind.color.opacity(0.85), kind.color],
                                         startPoint: .top, endPoint: .bottom))
                    .animation(.spring(response: 0.45, dampingFraction: 0.7), value: amount)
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
                        Text(kind == .walking ? Int(value).formatted() : "\(value.formatted()) \(unit.short)")
                            .font(.rounded(15, .bold))
                            .foregroundStyle(selected ? .white : Theme.ink)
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
                    if kind == .walking ? Int(clamped) % 1000 == 0 : Int((clamped * 10).rounded()) % 10 == 0 {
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
