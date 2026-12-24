import SwiftUI
import SwiftData

/// A glowing sun with slowly turning rays and the streak inside.
struct StreakSun: View {
    var streak: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spin = false

    var body: some View {
        ZStack {
            ZStack {
                ForEach(0..<16, id: \.self) { i in
                    let long = i % 2 == 0
                    Capsule()
                        .fill(long ? Theme.gold : Theme.goldDeep.opacity(0.75))
                        .frame(width: 7, height: long ? 26 : 16)
                        .offset(y: long ? -88 : -83)
                        .rotationEffect(.degrees(Double(i) * 22.5))
                }
            }
            .rotationEffect(.degrees(spin ? 360 : 0))
            .animation(.linear(duration: 45).repeatForever(autoreverses: false), value: spin)

            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xFFC25A), Theme.sprint],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().fill(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0)],
                                                      startPoint: .top, endPoint: .center)))
                .overlay(Circle().strokeBorder(Color.white, lineWidth: 4))
                .frame(width: 128, height: 128)
                .shadow(color: Theme.sprint.opacity(0.35), radius: 14, y: 6)

            // Dark text on the orange sun: easy to read (white on orange is too faint).
            VStack(spacing: -4) {
                Text("\(streak)")
                    .font(.rounded(50, .black))
                    .contentTransition(.numericText(value: Double(streak)))
                // "1 day", but "2 days": many languages need a different word for one.
                Text(streak == 1 ? String(localized: "streak.one", defaultValue: "day streak") : String(localized: "day streak"))
                    .font(.rounded(13, .heavy))
            }
            .foregroundStyle(Theme.ink)
        }
        .frame(width: 210, height: 210)
        .accessibilityElement(children: .combine)
        .onAppear { if !reduceMotion { spin = true } }
    }
}

private enum ChartRange: String, CaseIterable, Identifiable {
    case week, month, year
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: String(localized: "Week")
        case .month: String(localized: "Month")
        case .year: String(localized: "Year")
        }
    }
}

private struct BarItem: Identifiable {
    let id: Int
    let label: String
    let parts: [(color: Color, steps: Int)]
    /// false for days that haven't happened yet, so they stay out of the average.
    var counts: Bool = true
    var total: Int { parts.reduce(0) { $0 + $1.steps } }
}

/// The calendar screen: streak sun, month grid, the tapped day's details, and step charts.
struct CalendarView: View {
    var streak: Int
    var goal: Int
    var unit: DistanceUnit
    var onClose: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(HealthKitManager.self) private var health
    @Query(sort: \ActivityEntry.date, order: .reverse) private var entries: [ActivityEntry]

    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var visibleMonth = CalendarView.monthStart(of: .now)
    @State private var chartRange: ChartRange = .week
    @State private var chartShown = false
    @State private var showAdd = false
    @State private var showPaywall = false
    /// The log being changed with "Edit", if any.
    @State private var editing: ActivityEntry?
    @AppStorage(Keys.isPremium) private var isPremium = false
    @State private var showShare = false
    @Namespace private var tabs
    @AppStorage(Keys.selectedFriend) private var friendRaw = Friend.pip.rawValue
    private var friend: Friend { Friend(rawValue: friendRaw) ?? .pip }
    @AppStorage(Keys.selectedHabitat) private var habitatRaw = ""

    private let calendar = Calendar.current

    static func monthStart(of date: Date) -> Date {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: date)) ?? date
    }

    // MARK: Data

    private func entries(on day: Date) -> [ActivityEntry] {
        // Plain date comparisons: the year chart asks this for 365 days, so it must stay quick.
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        return entries.filter { $0.date >= start && $0.date < end }
    }

    private func healthSteps(on day: Date) -> Int {
        if calendar.isDateInToday(day) { return health.todaySteps }
        return health.dailySteps[calendar.startOfDay(for: day)] ?? 0
    }

    /// Steps per activity for a day (Apple Health counts as walking), in the usual activity order.
    private func parts(on day: Date) -> [(kind: ActivityKind, steps: Int)] {
        var sums: [ActivityKind: Int] = [.walking: healthSteps(on: day)]
        for entry in entries(on: day) { sums[entry.kind, default: 0] += entry.steps }
        return ActivityKind.allCases.compactMap { kind in
            guard let steps = sums[kind], steps > 0 else { return nil }
            return (kind, steps)
        }
    }

    private func total(on day: Date) -> Int {
        parts(on: day).reduce(0) { $0 + $1.steps }
    }

    private func segments(on day: Date) -> [FillSegment] {
        let g = Double(max(goal, 1))
        return parts(on: day).map {
            FillSegment(id: $0.kind.rawValue, color: $0.kind.color, amount: Double($0.steps) / g)
        }
    }

    /// Days in a row the goal was met, counting back from `day`.
    private func streak(endingOn day: Date) -> Int {
        var d = day
        var count = 0
        while count < 365, total(on: d) >= goal {
            count += 1
            d = calendar.date(byAdding: .day, value: -1, to: d) ?? d
        }
        return count
    }

    private var selectedTotal: Int { total(on: selectedDay) }

    /// Where a log for the selected day lands: right now for today, midday for an earlier day.
    private var loggedDate: Date {
        if calendar.isDateInToday(selectedDay) { return .now }
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: selectedDay) ?? selectedDay
    }

    /// Hand-added steps on that day, for the daily limit.
    private func addedSteps(on day: Date) -> Int {
        entries(on: day).reduce(0) { $0 + $1.steps }
    }

    /// Changing earlier days is a premium feature. Today is always open.
    private func canChange(_ day: Date) -> Bool {
        isPremium || calendar.isDateInToday(day)
    }
    /// The line under the sun: how many steps today keep the streak going.
    private var streakLine: String {
        let left = max(goal - total(on: .now), 0)
        if left == 0 { return String(localized: "Streak safe for today!") }
        if streak > 0 { return String(localized: "\(left.formatted()) more steps today keeps it going!") }
        return String(localized: "\(left.formatted()) more steps today starts a streak!")
    }

    private var selectedPercent: Int { Int((Double(selectedTotal) / Double(max(goal, 1)) * 100).rounded()) }

    // MARK: Body

    var body: some View {
        VStack(spacing: 0) {
            topRow
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    StreakSun(streak: streak)
                        .padding(.top, 2)
                    Text(streakLine)
                        .font(.rounded(14, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.top, -6)
                    monthCard.padding(.top, 16)
                    dayCard.padding(.top, 16)
                    chartCard.padding(.top, 16)
                }
                .padding(.bottom, 40)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .simultaneousGesture(
            DragGesture(minimumDistance: 24).onEnded { value in
                if value.translation.width < -80, abs(value.translation.height) < 60 { onClose() }
            }
        )
        .fullScreenCover(isPresented: $showAdd) {
            AddActivityView(kind: .walking, unit: unit, date: loggedDate,
                            alreadyAdded: addedSteps(on: selectedDay)) { entry in
                context.insert(entry)
            }
        }
        .fullScreenCover(item: $editing) { old in
            // Editing swaps the old log for a new one on the same day and time.
            AddActivityView(kind: old.kind, unit: old.isLegacyWalkSteps ? unit : old.unit,
                            allowKindSwitch: false, date: old.date,
                            alreadyAdded: addedSteps(on: old.date) - old.steps,
                            startAmount: old.isLegacyWalkSteps ? nil : old.amount) { entry in
                context.delete(old)
                context.insert(entry)
            }
        }
        .paywallCover(isPresented: $showPaywall)
        .sheet(isPresented: $showShare) {
            GoalCelebrationView(data: ShareCardData(
                date: selectedDay,
                segments: segments(on: selectedDay),
                kinds: parts(on: selectedDay).map(\.kind),
                steps: selectedTotal,
                goal: goal,
                streak: streak(endingOn: selectedDay),
                friend: friend,
                habitat: Habitat(rawValue: habitatRaw)))
                .presentationDetents([.large])
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7).delay(0.25)) { chartShown = true }
        }
        .onChange(of: chartRange) { _, _ in
            chartShown = false
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.6)) { chartShown = true }
            }
        }
    }

    // MARK: Top

    private var topRow: some View {
        HStack {
            Text("Calendar")
                .font(.rounded(24, .black))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(SoftButtonStyle(shape: Circle()))
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: Month

    private var canGoForward: Bool {
        guard let next = calendar.date(byAdding: .month, value: 1, to: visibleMonth) else { return false }
        return next <= Date.now
    }

    /// The month on its own soft card: header, weekday letters, days, and the key.
    private var monthCard: some View {
        VStack(spacing: 0) {
            monthHeader
            weekdayRow.padding(.top, 12)
            monthGrid.padding(.top, 2)
            legend.padding(.top, 8)
        }
        .padding(.vertical, 14)
        .softCard()
        .padding(.horizontal, 16)
    }

    private var monthHeader: some View {
        HStack(spacing: 8) {
            Button { changeMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(SoftButtonStyle(shape: Circle(), fill: Theme.background))
            Spacer(minLength: 0)
            Text(selectedDay.formatted(.dateTime.month(.wide).day().year()))
                .font(.rounded(20, .heavy))
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Button { changeMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(canGoForward ? 0.6 : 0.15))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(SoftButtonStyle(shape: Circle(), fill: Theme.background))
            .disabled(!canGoForward)
        }
        .padding(.horizontal, 16)
    }

    private func changeMonth(by delta: Int) {
        guard let new = calendar.date(byAdding: .month, value: delta, to: visibleMonth), new <= Date.now else { return }
        Haptics.soft()
        let dayNumber = calendar.component(.day, from: selectedDay)
        let count = calendar.range(of: .day, in: .month, for: new)?.count ?? 28
        var target = calendar.date(byAdding: .day, value: min(dayNumber, count) - 1, to: new) ?? new
        if target > Date.now { target = calendar.startOfDay(for: .now) }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            visibleMonth = new
            selectedDay = target
        }
    }

    private var weekdayLetters: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(weekdayLetters.enumerated()), id: \.offset) { _, letter in
                Text(letter)
                    .font(.rounded(12, .heavy))
                    .foregroundStyle(Theme.ink.opacity(0.35))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 10)
    }

    private var monthCells: [Date?] {
        guard let dayRange = calendar.range(of: .day, in: .month, for: visibleMonth) else { return [] }
        let lead = (calendar.component(.weekday, from: visibleMonth) - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: lead)
        for d in dayRange {
            cells.append(calendar.date(byAdding: .day, value: d - 1, to: visibleMonth))
        }
        return cells
    }

    private var monthGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
            ForEach(Array(monthCells.enumerated()), id: \.offset) { _, date in
                dayCell(date)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
    }

    @ViewBuilder
    private func dayCell(_ date: Date?) -> some View {
        if let date {
            let future = date > Date.now
            let dayParts = future ? [] : parts(on: date)
            let value = Double(dayParts.reduce(0) { $0 + $1.steps }) / Double(max(goal, 1))
            let met = value >= 1
            let isToday = calendar.isDateInToday(date)
            let selected = calendar.isDate(date, inSameDayAs: selectedDay)
            Button {
                Haptics.soft()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { selectedDay = date }
            } label: {
                VStack(spacing: 3) {
                    ZStack {
                        if met {
                            Circle().fill(Theme.sprint)
                                .overlay(Circle().fill(LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0)],
                                                                      startPoint: .top, endPoint: .center)))
                        } else if isToday {
                            // Today's ring shows the colors of the activities done so far.
                            ActivityRing(segments: segments(on: date), lineWidth: 3)
                        } else if !future {
                            Circle().stroke(Theme.track, lineWidth: 3)
                            if value > 0 {
                                Circle()
                                    .trim(from: 0, to: min(value, 1))
                                    .stroke(Theme.gold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                            }
                        }
                        Text("\(calendar.component(.day, from: date))")
                            .font(.rounded(15, .heavy))
                            .foregroundStyle(Theme.ink.opacity(future ? 0.22 : 1))
                        if selected {
                            Circle().stroke(Theme.ink, lineWidth: 2.5).padding(-5)
                        }
                    }
                    .frame(width: 36, height: 36)

                    // A little dot for each activity done that day.
                    HStack(spacing: 2) {
                        ForEach(dayParts.map { $0.kind }, id: \.self) { kind in
                            Circle().fill(kind.color).frame(width: 5, height: 5)
                        }
                    }
                    .frame(height: 5)
                }
                .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(SquishStyle())
            .disabled(future)
        } else {
            Color.clear.frame(height: 52)
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            HStack(spacing: 6) {
                Circle().fill(Theme.sprint).frame(width: 10, height: 10)
                Text("Goal reached")
            }
            HStack(spacing: 6) {
                Circle().stroke(Theme.gold, lineWidth: 2.5).frame(width: 10, height: 10)
                Text("Progress")
            }
            HStack(spacing: 6) {
                HStack(spacing: 2) {
                    Circle().fill(ActivityKind.running.color).frame(width: 5, height: 5)
                    Circle().fill(ActivityKind.cycling.color).frame(width: 5, height: 5)
                }
                Text("Activities")
            }
        }
        .font(.rounded(12, .bold))
        .foregroundStyle(Theme.ink.opacity(0.55))
    }

    // MARK: The tapped day

    private var dayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                PipFillView(segments: segments(on: selectedDay))
                    .frame(width: 92, height: 108)

                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedDay.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                        .font(.rounded(12, .heavy))
                        .kerning(1)
                        .foregroundStyle(Theme.goldDeep)
                    Text(selectedTotal.formatted())
                        .font(.rounded(32, .black))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText(value: Double(selectedTotal)))
                    Text("steps · \(selectedPercent)% of your goal")
                        .font(.rounded(13, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.5))
                    HStack(spacing: 8) {
                        if calendar.isDateInToday(selectedDay) {
                            chip(String(localized: "Add activity"), icon: .plus) { showAdd = true }
                        } else if canChange(selectedDay) {
                            chip(String(localized: "Add missed"), icon: .plus) { showAdd = true }
                        } else {
                            chip(String(localized: "Add missed"), icon: .lock) { Haptics.soft(); showPaywall = true }
                        }
                        if selectedTotal >= goal {
                            chip(String(localized: "Share"), icon: .share) { showShare = true }
                        }
                    }
                    .padding(.top, 8)
                }
                Spacer(minLength: 0)
            }

            let dayEntries = entries(on: selectedDay).sorted { $0.date < $1.date }
            let walkingFromHealth = healthSteps(on: selectedDay)
            VStack(spacing: 8) {
                if walkingFromHealth > 0 {
                    logRow(kind: .walking, title: String(localized: "Walking"),
                           detail: String(localized: "\(walkingFromHealth.formatted()) steps"), trailing: String(localized: "Apple Health"))
                }
                ForEach(dayEntries) { entry in
                    logRow(kind: entry.kind, title: entry.kind.title,
                           detail: entry.detailText,
                           trailing: entry.date.formatted(date: .omitted, time: .shortened))
                        .contextMenu {
                            if canChange(entry.date) {
                                Button {
                                    editing = entry
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                            } else {
                                Button {
                                    showPaywall = true
                                } label: {
                                    Label("Edit (Premium)", systemImage: "lock.fill")
                                }
                            }
                            Button(role: .destructive) {
                                withAnimation { context.delete(entry) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
                if walkingFromHealth == 0 && dayEntries.isEmpty {
                    Text("No entries")
                        .font(.rounded(14, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.4))
                        .padding(.vertical, 6)
                }
            }
        }
        .padding(18)
        .softCard()
        .padding(.horizontal, 16)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: selectedTotal)
    }

    private func chip(_ title: String, icon: AppIcon, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 5) {
                IconView(icon, size: icon == .lock ? 16 : 14)
                Text(title)
            }
            .font(.rounded(13, .heavy))
            .foregroundStyle(Theme.brandText)
            .padding(.horizontal, 12)
            .frame(height: 34)
        }
        .buttonStyle(SoftButtonStyle(shape: Capsule(), fill: Theme.brandTint,
                                     lip: Theme.brandTint.blended(with: Theme.brandText, 0.25)))
    }

    private func logRow(kind: ActivityKind, title: String, detail: String, trailing: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: kind.symbol)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .frame(width: 38, height: 38)
                .background(Circle().fill(kind.color.opacity(0.7)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
                Text(detail).font(.rounded(13, .medium)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(trailing).font(.rounded(13, .semibold)).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    // MARK: Chart

    private var chartBars: [BarItem] {
        let today = calendar.startOfDay(for: .now)
        func dayBar(_ i: Int, daysAgo: Int, label: String) -> BarItem {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            return BarItem(id: i, label: label, parts: parts(on: day).map { ($0.kind.color, $0.steps) })
        }
        switch chartRange {
        case .week:
            return (0..<7).map { i in
                let daysAgo = 6 - i
                let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
                return dayBar(i, daysAgo: daysAgo, label: day.formatted(.dateTime.weekday(.narrow)))
            }
        case .month:
            // The month shown in the calendar above, one bar per day, labeled 1, 8, 15, 22, 29.
            let dayCount = calendar.range(of: .day, in: .month, for: visibleMonth)?.count ?? 30
            return (0..<dayCount).map { i in
                let day = calendar.date(byAdding: .day, value: i, to: visibleMonth) ?? visibleMonth
                let future = day > Date.now
                let number = i + 1
                return BarItem(id: i,
                               label: [1, 8, 15, 22, 29].contains(number) ? "\(number)" : "",
                               parts: future ? [] : parts(on: day).map { ($0.kind.color, $0.steps) },
                               counts: !future)
            }
        case .year:
            let thisMonth = CalendarView.monthStart(of: .now)
            return (0..<12).map { i in
                let start = calendar.date(byAdding: .month, value: -(11 - i), to: thisMonth) ?? thisMonth
                let dayCount: Int = (i == 11)
                    ? calendar.component(.day, from: today)
                    : (calendar.range(of: .day, in: .month, for: start)?.count ?? 30)
                var sums: [ActivityKind: Int] = [:]
                for d in 0..<dayCount {
                    guard let day = calendar.date(byAdding: .day, value: d, to: start) else { continue }
                    for part in parts(on: day) { sums[part.kind, default: 0] += part.steps }
                }
                let averaged = ActivityKind.allCases.compactMap { kind -> (color: Color, steps: Int)? in
                    guard let s = sums[kind], s > 0 else { return nil }
                    return (kind.color, s / max(dayCount, 1))
                }
                return BarItem(id: i, label: start.formatted(.dateTime.month(.narrow)), parts: averaged)
            }
        }
    }

    private var chartTitle: String {
        switch chartRange {
        case .week: String(localized: "Last 7 days")
        case .month: visibleMonth.formatted(.dateTime.month(.wide).year())
        case .year: String(localized: "Last 12 months")
        }
    }

    private var chartCard: some View {
        let bars = chartBars
        let counted = bars.filter(\.counts)
        let average = counted.isEmpty ? 0 : counted.reduce(0) { $0 + $1.total } / counted.count
        let maxValue = max(Double(goal) * 1.15, Double(bars.map(\.total).max() ?? 0) * 1.05)
        let gap: CGFloat = bars.count > 12 ? 3 : 10
        return VStack(spacing: 0) {
            rangePicker

            Text(chartTitle)
                .font(.rounded(17, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.top, 14)
            Text("Average \(average.formatted()) steps a day")
                .font(.rounded(13, .bold))
                .foregroundStyle(Theme.ink.opacity(0.45))

            GeometryReader { geo in
                let h = geo.size.height
                ZStack(alignment: .bottom) {
                    Path { p in
                        let y = h - h * CGFloat(Double(goal) / maxValue)
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                    .stroke(Theme.sprint.opacity(0.6), style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
                    Text("Goal \(goal.formatted())")
                        .font(.rounded(10, .heavy))
                        .foregroundStyle(Theme.brandText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.white.opacity(0.9)))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .position(x: geo.size.width / 2, y: max(h - h * CGFloat(Double(goal) / maxValue) - 11, 8))
                        .zIndex(1)

                    HStack(alignment: .bottom, spacing: gap) {
                        ForEach(bars) { bar in
                            VStack(spacing: 0) {
                                if bar.total == 0 {
                                    Capsule().fill(Theme.silhouette).frame(height: 4)
                                }
                                ForEach(Array(bar.parts.enumerated().reversed()), id: \.offset) { _, part in
                                    Rectangle()
                                        .fill(part.color)
                                        .frame(height: chartShown ? h * CGFloat(Double(part.steps) / maxValue) : 0)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
            }
            .frame(height: 150)
            .padding(.top, 18)

            HStack(spacing: gap) {
                ForEach(bars) { bar in
                    Text(bar.label)
                        .font(.rounded(11, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.4))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 8)
        }
        .padding(18)
        .softCard()
        .padding(.horizontal, 16)
    }

    private var rangePicker: some View {
        HStack(spacing: 0) {
            ForEach(ChartRange.allCases) { r in
                Button {
                    Haptics.soft()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { chartRange = r }
                } label: {
                    Text(r.title)
                        .font(.rounded(13, .heavy))
                        .foregroundStyle(chartRange == r ? Theme.ink : Theme.ink.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if chartRange == r {
                                Capsule()
                                    .fill(.white)
                                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                    .matchedGeometryEffect(id: "tab", in: tabs)
                            }
                        }
                }
                .buttonStyle(TapAreaStyle())
            }
        }
        .padding(3)
        .background(Capsule().fill(Theme.track))
    }
}
