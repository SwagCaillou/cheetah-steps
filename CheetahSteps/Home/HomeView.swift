import SwiftUI
import SwiftData
import WidgetKit

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(HealthKitManager.self) private var health
    @Environment(MotionManager.self) private var motion
    @Environment(WatchSync.self) private var watchSync
    @Environment(PremiumStore.self) private var store
    @Query(sort: \ActivityEntry.date, order: .reverse) private var entries: [ActivityEntry]

    @AppStorage(Keys.dailyGoal) private var goal = GoalCalculator.commonGoal
    @AppStorage(Keys.distanceUnit) private var unitRaw = DistanceUnit.miles.rawValue
    @AppStorage(Keys.lastCelebratedDay) private var lastCelebratedDay = ""

    /// The activity centered in the swipeable row. Walking starts in the middle.
    @State private var carouselKind: ActivityKind? = .walking
    @State private var revealColors = false
    @State private var revealID = 0
    @State private var showAdd = Demo.shot == "polishAdd" || Demo.shot == "polishType"
    @State private var showSettings = Demo.shot.hasPrefix("settings")
    @State private var showPaywall = Demo.shot == "saleFull"
    @State private var runBurst = false
    @State private var runBurstID = 0
    @State private var pipBounce = false
    @State private var showConfetti = false
    @State private var showShareCard = ["storeShare", "polishShare", "shareFree"].contains(Demo.shot)
    @State private var cheerOnOpen = false
    @State private var showCalendar = Demo.shot == "storeCalendar" || Demo.shot == "polishCalendar"
    @State private var showFriends = Demo.shot == "friendsFree" || Demo.shot == "storeHabitats" || Demo.shot == "polishHabitats"
    /// Unlock screens waiting their turn (new friends and habitats), the one showing now, and the
    /// one that was showing last (so closing it with a button or a swipe counts the same).
    @State private var revealQueue: [Reveal] = []
    @State private var currentReveal: Reveal?
    @State private var lastReveal: Reveal?
    @State private var stats = MilestoneStats()
    @AppStorage(Keys.selectedFriend) private var friendRaw = Friend.pip.rawValue
    @AppStorage(Keys.terryUnlocked) private var terryUnlocked = false
    @AppStorage(Keys.selectedHabitat) private var habitatRaw = ""
    @AppStorage(Keys.unlockedHabitats) private var unlockedHabitatsRaw = ""
    @AppStorage(Keys.testStage) private var testStage = 0
    @AppStorage(Keys.isPremium) private var isPremium = false
    @AppStorage(Keys.askedForReview) private var askedForReview = false
    @AppStorage(Keys.askedForInvite) private var askedForInvite = false
    /// The Jungle invite popup waits for its turn, like the rating popup.
    @State private var inviteDue = false
    @State private var showInvitePrompt = false
    @AppStorage(Keys.friendJoined) private var friendJoined = false
    /// When onboarding was finished: only activities added after it unlock the Pond.
    @AppStorage(Keys.onboardedAt) private var onboardedAt = 0.0
    /// The rating popup waits for its turn after the Pond celebration.
    @State private var ratingDue = false
    @State private var showRatingPrompt = false
    /// The rating popup showed during this visit, so the invite popup waits for the next one.
    @State private var askedThisVisit = false
    /// Pip's deal for free members (see SaleOffer).
    @State private var showDeal = Demo.shot == "sale"
    /// Something already popped up by itself during this visit, so Pip's deal waits for the next one.
    @State private var popupThisVisit = false

    private let calendar = Calendar.current
    private var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    // MARK: Totals

    private var todayEntries: [ActivityEntry] { entries.filter { calendar.isDateInToday($0.date) } }
    private var manualStepsToday: Int { todayEntries.reduce(0) { $0 + $1.steps } }
    private var totalSteps: Int { health.todaySteps + manualStepsToday }
    private var selectedKind: ActivityKind { carouselKind ?? .walking }
    private var friend: Friend { Friend(rawValue: friendRaw) ?? .pip }
    /// nil until the player unlocks and picks one: then the plain cream background.
    private var habitat: Habitat? {
        guard let h = Habitat(rawValue: habitatRaw), unlockedHabitats.contains(h.rawValue) else { return nil }
        return h
    }
    private var unlockedHabitats: Set<String> { Set(unlockedHabitatsRaw.split(separator: ",").map(String.init)) }

    /// Colored stripes for Pip: Apple Health steps (as walking) first, then each manual log
    /// in the order it was added. Back-to-back logs of the same activity share one stripe.
    private var fillSegments: [FillSegment] {
        let g = Double(max(goal, 1))
        var segs: [(kind: ActivityKind, seg: FillSegment)] = []
        if health.todaySteps > 0 {
            segs.append((.walking, FillSegment(id: "health", color: ActivityKind.walking.color, amount: Double(health.todaySteps) / g)))
        }
        for entry in todayEntries.sorted(by: { $0.date < $1.date }) {
            let amount = Double(entry.steps) / g
            if let last = segs.last, last.kind == entry.kind {
                segs[segs.count - 1].seg.amount += amount
            } else {
                // Numbered ids: two logs saved at the same moment must still be two stripes.
                segs.append((entry.kind, FillSegment(id: "e\(segs.count)", color: entry.kind.color, amount: amount)))
            }
        }
        return segs.map(\.seg)
    }
    /// Activities done today, in the app's usual order (Apple Health steps count as walking).
    private var kindsToday: [ActivityKind] {
        var done = Set(todayEntries.map(\.kind))
        if health.todaySteps > 0 { done.insert(.walking) }
        return ActivityKind.allCases.filter { done.contains($0) }
    }
    private var shareCardData: ShareCardData {
        ShareCardData(date: .now, segments: fillSegments, kinds: kindsToday, steps: totalSteps,
                      goal: goal, streak: streak, friend: friend, habitat: habitat)
    }
    private var todayKey: String {
        let d = calendar.dateComponents([.year, .month, .day], from: .now)
        return "\(d.year ?? 0)-\(d.month ?? 0)-\(d.day ?? 0)"
    }

    /// Shows the share card the first time the goal is reached each day.
    private func celebrateIfNeeded() {
        guard goalReached, lastCelebratedDay != todayKey else { return }
        lastCelebratedDay = todayKey
        cheerOnOpen = true
        popupThisVisit = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { showShareCard = true }
    }

    private var percent: Int { Int((Double(totalSteps) / Double(max(goal, 1)) * 100).rounded()) }
    private var goalReached: Bool { totalSteps >= goal }
    /// Pip runs in place while the phone detects running, and for a moment after each add.
    private var pipRunning: Bool { motion.isRunning || runBurst }

    private func total(on day: Date) -> Int {
        let start = calendar.startOfDay(for: day)
        let fromHealth = calendar.isDateInToday(day) ? health.todaySteps : (health.dailySteps[start] ?? 0)
        // Plain date comparisons: much faster than asking the calendar about every log, which
        // matters for the streak (up to a year of days) once someone has many logs.
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let manual = entries.reduce(0) { $1.date >= start && $1.date < end ? $0 + $1.steps : $0 }
        return fromHealth + manual
    }

    /// Days in a row the goal was met. Today counts once it's reached; until then the streak runs to yesterday.
    private var streak: Int {
        var day = Date()
        if total(on: day) < goal { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while count < 365, total(on: day) >= goal {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    // MARK: Apple Watch

    /// Today's numbers for the watch app.
    private var watchSnapshot: WatchSnapshot {
        var stripes: [WatchStripe] = []
        for entry in todayEntries.sorted(by: { $0.date < $1.date }) {
            if let last = stripes.last, last.kindRaw == entry.kindRaw {
                stripes[stripes.count - 1].steps += entry.steps
            } else {
                stripes.append(WatchStripe(kindRaw: entry.kindRaw, steps: entry.steps))
            }
        }
        return WatchSnapshot(day: calendar.startOfDay(for: .now), goal: goal, healthSteps: health.todaySteps,
                             manual: stripes, appliedWatchIDs: Array(WatchSync.appliedIDs.suffix(50)),
                             streak: streak, friend: friendRaw, isPremium: isPremium, unitRaw: unitRaw)
    }

    /// Saves activities added on the watch, then tells the watch they are in.
    private func saveWatchEntries() {
        let new = watchSync.incoming
        guard !new.isEmpty else { return }
        for item in new {
            context.insert(ActivityEntry(kind: item.kind, amount: item.amount, unit: item.unit, date: item.date))
        }
        try? context.save()
        watchSync.markSaved(new)
        watchSync.send(watchSnapshot)
    }

    // MARK: Widgets

    /// Today's numbers for the Home Screen and Lock Screen widgets.
    private var widgetData: TodayWidgetData {
        let snapshot = watchSnapshot
        return TodayWidgetData(day: snapshot.day, goal: goal, healthSteps: health.todaySteps,
                               manual: snapshot.manual, streak: streak, friend: friendRaw,
                               habitat: habitat?.rawValue ?? "", isPremium: isPremium, unitRaw: unitRaw)
    }

    private func updateWidgets(_ data: TodayWidgetData) {
        guard !Demo.isOn else { return }
        data.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Saves activities added with the widget's quick add buttons.
    private func saveWidgetAdds() {
        guard !Demo.isOn else { return }
        let new = WidgetInbox.takeAll()
        guard !new.isEmpty else { return }
        for item in new {
            let entry = ActivityEntry(kind: item.kind, amount: item.amount, unit: item.unit, date: item.date)
            entry.addedAt = item.date   // added on the widget at that moment, not later
            context.insert(entry)
        }
        try? context.save()
    }

    /// Links from the widgets: cheetahsteps://add, cheetahsteps://premium, cheetahsteps://home.
    private func openWidgetLink(_ url: URL) {
        guard url.scheme == "cheetahsteps" else { return }
        switch url.host {
        case "add":
            showSettings = false
            showAdd = true
        case "premium":
            showSettings = false
            if !isPremium { showPaywall = true }
        default:
            break
        }
    }

    // MARK: Body

    // Put together in four steps, because Swift can't handle one very long list: what you see, the pages
    // and popups that open on top of it, what can unlock something, and everything else.

    var body: some View {
        pageWithUnlocks
            .task {
                dropPremiumPicksIfFree()
                if Demo.isOn {
                    if Demo.shot == "terryFree" { currentReveal = .friend(.terry) }
                    return
                }
                await ReminderScheduler.refreshIfEnabled()
                await health.refresh()
                motion.start()
                showConfetti = goalReached
                ProgressLog.recordFriend(friend)
                celebrateIfNeeded()
                checkUnlocks()
                saveWatchEntries()
                saveWidgetAdds()
                watchSync.send(watchSnapshot)
                updateWidgets(widgetData)
                // The app was closed before the rating popup got its turn after the Pond: now it does.
                if !askedForReview, revealQueue.isEmpty, unlockedHabitats.contains(Habitat.pond.rawValue) {
                    ratingDue = true
                    showNextPopup(after: 2.5)
                }
                offerDealSoon()
                await checkFriendInvite()
            }
            .onChange(of: isPremium) { _, _ in dropPremiumPicksIfFree() }
            .animation(.easeInOut(duration: 0.5), value: habitatRaw)
            .onChange(of: scenePhase) { _, phase in
                guard !Demo.isOn else { return }
                if phase == .active {
                    saveWidgetAdds()
                    Task {
                        await health.refresh()
                        offerDealSoon()
                        await checkFriendInvite()
                    }
                    motion.start()
                } else {
                    motion.pauseSensor()
                    if phase == .background {
                        askedThisVisit = false
                        popupThisVisit = false
                    }
                }
            }
            .onChange(of: watchSnapshot) { _, snapshot in watchSync.send(snapshot) }
            .onChange(of: widgetData) { _, data in updateWidgets(data) }
            .onOpenURL { url in openWidgetLink(url) }
            .onChange(of: watchSync.incoming) { _, _ in saveWatchEntries() }
            .onChange(of: motion.isRunning) { _, running in
                if running { Haptics.tap() }
            }
    }

    /// Everything that can unlock a friend or a habitat, or reach the day's goal.
    private var pageWithUnlocks: some View {
        pageWithPopups
            .onChange(of: friendJoined) { _, _ in checkUnlocks() }
            .onChange(of: testStage) { _, _ in checkUnlocks() }
            .onChange(of: friendRaw) { _, _ in
                ProgressLog.recordFriend(friend)
                checkUnlocks()
            }
            .onChange(of: goalReached) { _, reached in
                withAnimation(.easeInOut(duration: 0.6)) { showConfetti = reached }
                if reached {
                    Haptics.success()
                    celebrateIfNeeded()
                    checkUnlocks()
                }
            }
            .onChange(of: totalSteps) { _, _ in checkUnlocks() }
    }

    /// The pages and popups on top of the home screen. When one closes, the next popup gets its turn.
    private var pageWithPopups: some View {
        page
            .fullScreenCover(isPresented: $showAdd) {
                AddActivityView(kind: selectedKind, unit: unit, alreadyAdded: manualStepsToday) { entry in
                    log(entry)
                }
            }
            .fullScreenCover(isPresented: $showSettings) {
                SettingsView()
            }
            .paywallCover(isPresented: $showPaywall, deal: Demo.shot == "saleFull")
            .sheet(item: $currentReveal, onDismiss: {
                // The rating popup comes about 2 seconds after the Pond celebration closes, whether it
                // was closed with a button or swiped away.
                if lastReveal == .habitat(.pond), !askedForReview, !Demo.isOn { ratingDue = true }
                lastReveal = nil
                showNextPopup(after: ratingDue && revealQueue.isEmpty ? 2 : 0.6)
            }) { reveal in
                switch reveal {
                case .friend(let newFriend):
                    FriendUnlockView(friend: newFriend) { switchNow in
                        if switchNow { friendRaw = newFriend.rawValue }
                        currentReveal = nil
                    }
                case .habitat(let newHabitat):
                    HabitatUnlockView(habitat: newHabitat) { useNow in
                        if useNow { withAnimation(.easeInOut(duration: 0.5)) { habitatRaw = newHabitat.rawValue } }
                        currentReveal = nil
                    }
                }
            }
            .sheet(isPresented: $showShareCard) {
                GoalCelebrationView(data: shareCardData, playCheer: cheerOnOpen)
                    .onDisappear { cheerOnOpen = false }
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showRatingPrompt, onDismiss: {
                showNextPopup(after: 0.6)
            }) {
                RatingPromptView()
                    .presentationDetents([.height(560)])
                    .presentationCornerRadius(34)
            }
            .inviteJunglePrompt(isPresented: $showInvitePrompt) {
                showNextPopup(after: 0.6)
            }
            .sheet(isPresented: $showDeal, onDismiss: {
                showNextPopup(after: 0.6)
            }) {
                SaleOfferView()
            }
            .onChange(of: showSettings) { _, open in
                if !open { showNextPopup(after: 0.6) }
            }
            .onChange(of: showAdd) { _, open in
                // After Pip's little run, and after anything the new activity unlocked.
                if !open { showNextPopup(after: 4) }
            }
            .onChange(of: showPaywall) { _, open in
                if open {
                    popupThisVisit = true   // Pip's deal doesn't chase someone who has just closed the paywall.
                } else {
                    showNextPopup(after: 0.6)
                }
            }
            .onChange(of: showShareCard) { _, shown in
                if !shown { showNextPopup(after: 0.6) }
            }
    }

    private var page: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let habitat {
                HabitatBackdrop(habitat: habitat)
                    .transition(.opacity)
                    .id(habitat)
            }

            if showConfetti {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        topBar.simultaneousGesture(swipeNav())
                        header.padding(.top, 10).simultaneousGesture(swipeNav())
                        hero.simultaneousGesture(swipeNav())
                        addControls.padding(.top, 4)
                        weekStrip.padding(.top, 30).simultaneousGesture(swipeNav())
                        todayLog.padding(.top, 18).simultaneousGesture(swipeNav())
                        DailyTipsSection(onPanel: habitat != nil).padding(.top, 28).id("tips")
                    }
                    .padding(.bottom, 40)
                }
                .onAppear {
                    if Demo.shot == "polishTips" {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo("tips", anchor: .bottom) }
                    }
                }
            }
            // Typing on a page above this one must not shrink the friend here.
            .ignoresSafeArea(.keyboard)

            if showCalendar {
                CalendarView(streak: streak, goal: goal, unit: unit) { closeCalendar() }
                    .transition(.move(edge: .leading))
                    .zIndex(2)
            }

            if showFriends {
                FriendsView(stats: stats) { closeFriends() }
                    .transition(.move(edge: .trailing))
                    .zIndex(2)
            }
        }
    }

    /// Friends and habitats are Premium: a free member (or one whose subscription ended) goes back
    /// to Pip and the plain background. Nothing earned is lost; it comes back with Premium.
    private func dropPremiumPicksIfFree() {
        guard !isPremium else { return }
        if friendRaw != Friend.pip.rawValue { friendRaw = Friend.pip.rawValue }
        // Pond and Jungle stay usable for everyone once earned.
        if !habitatRaw.isEmpty, Habitat(rawValue: habitatRaw)?.freeToUse != true { habitatRaw = "" }
    }

    /// Free members can only log walking.
    private func isLocked(_ kind: ActivityKind) -> Bool { !isPremium && kind != .walking }

    // MARK: Sections

    /// Swipe right (calendar) or left (friends) anywhere on the home screen except the activity row.
    private func swipeNav() -> some Gesture {
        DragGesture(minimumDistance: 24).onEnded { value in
            guard abs(value.translation.height) < 60 else { return }
            if value.translation.width > 80 { openCalendar() }
            else if value.translation.width < -80 { openFriends() }
        }
    }

    private func openFriends() {
        Haptics.soft()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { showFriends = true }
    }

    private func closeFriends() {
        Haptics.soft()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { showFriends = false }
        showNextPopup(after: 0.7)
    }

    // MARK: Unlocking friends and habitats

    /// Steps per day (Apple Health and manual logs together) for every day we can read.
    private func dailyTotals() -> [Date: Int] {
        var days: [Date: Int] = [:]
        for (day, steps) in health.dailySteps { days[calendar.startOfDay(for: day), default: 0] += steps }
        days[calendar.startOfDay(for: .now)] = health.todaySteps
        // Logs added later for an earlier day never count toward milestones.
        for entry in entries where !entry.isBackfilled {
            days[calendar.startOfDay(for: entry.date), default: 0] += entry.steps
        }
        return days
    }

    /// Saves today's progress, then unlocks Terry (first goal ever) and any habitat whose milestone is reached.
    private func checkUnlocks() {
        stats = ProgressLog.update(totals: dailyTotals(), goal: goal, earliestLog: entries.last { !$0.isBackfilled }?.date)
        stats.addedActivity = entries.contains { $0.isAdded(afterOnboardingAt: onboardedAt) }
        stats.friendJoined = friendJoined
        // Testing switch in Settings: pretend you already reached the first N milestones.
        for h in Habitat.allCases.prefix(BuildFlags.testingTools ? testStage : 0) {
            stats.goalDays = max(stats.goalDays, h.measure == .goalDays ? h.target : 0)
            stats.totalSteps = max(stats.totalSteps, h.measure == .totalSteps ? h.target : 0)
            stats.pipStreak = max(stats.pipStreak, h.measure == .pipStreak ? h.target : 0)
            stats.bestPipStreak = max(stats.bestPipStreak, stats.pipStreak)
            if h.measure == .firstActivity { stats.addedActivity = true }
            if h.measure == .friendJoined { stats.friendJoined = true }
        }
        var newOnes: [Reveal] = []

        if !terryUnlocked, stats.goalDays >= 1 || goalReached {
            terryUnlocked = true
            newOnes.append(.friend(.terry))
        }

        var unlocked = unlockedHabitats
        for h in Habitat.allCases where !unlocked.contains(h.rawValue) && h.isReached(stats) {
            unlocked.insert(h.rawValue)
            newOnes.append(.habitat(h))
        }
        if !newOnes.isEmpty {
            unlockedHabitatsRaw = Habitat.allCases.map(\.rawValue).filter(unlocked.contains).joined(separator: ",")
            revealQueue.append(contentsOf: newOnes)
            showNextPopup(after: 2.0)
        }
        // Once, after the second goal day: invite a friend to unlock the Jungle. The rating popup goes
        // first, unless the Pond is still locked and it has nothing to follow. Never both in one visit.
        let ratingHadItsTurn = askedForReview || !unlocked.contains(Habitat.pond.rawValue)
        if !Demo.isOn, !askedForInvite, !inviteDue, ratingHadItsTurn, !askedThisVisit,
           !stats.friendJoined, stats.goalDays >= 2 {
            inviteDue = true
            showNextPopup(after: 2.5)
        }
    }

    /// Jungle: looks in iCloud for a friend who joined with your invite code.
    private func checkFriendInvite() async {
        await Invites.retryPending()
        guard !friendJoined else { return }
        if await Invites.friendHasJoined() { friendJoined = true }
    }

    /// Pip's deal comes a few seconds after the app opens, so Pip and the numbers are seen first.
    private func offerDealSoon() {
        guard !isPremium, SaleOffer.isDue() else { return }
        Task {
            // Apple's prices may not be in yet if the app was opened without internet.
            if store.products[PremiumStore.lifetimeDealID] == nil { await store.loadProducts() }
            try? await Task.sleep(for: .seconds(3))
            presentUnlockIfReady()
        }
    }

    /// Gives the next waiting popup its turn, a moment from now.
    private func showNextPopup(after seconds: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { presentUnlockIfReady() }
    }

    /// Shows the next unlock once the share card, calendar, friends screen and settings are out of the way.
    /// Then, one at a time: the rating popup, the invite popup and Pip's deal.
    private func presentUnlockIfReady() {
        guard currentReveal == nil, !showRatingPrompt, !showInvitePrompt, !showDeal, !showPaywall,
              !showShareCard, !showAdd, !showCalendar, !showFriends, !showSettings else { return }
        if !revealQueue.isEmpty {
            let next = revealQueue.removeFirst()
            currentReveal = next
            lastReveal = next
        } else if ratingDue {
            ratingDue = false
            askedForReview = true
            askedThisVisit = true
            showRatingPrompt = true
        } else if inviteDue, !askedThisVisit {
            inviteDue = false
            askedForInvite = true
            showInvitePrompt = true
        } else if !popupThisVisit, !isPremium, store.dealIsReady, SaleOffer.isDue() {
            SaleOffer.scheduleNext()
            showDeal = true
        } else {
            return
        }
        popupThisVisit = true
    }

    private func openCalendar() {
        Haptics.soft()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { showCalendar = true }
    }

    private func closeCalendar() {
        Haptics.soft()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { showCalendar = false }
        showNextPopup(after: 0.7)
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            Button { openCalendar() } label: {
                HStack(spacing: 6) {
                    IconView(.flame, size: 22)
                        .saturation(streak > 0 ? 1 : 0)
                        .opacity(streak > 0 ? 1 : 0.45)
                    Text("\(streak)")
                        .font(.rounded(16, .black))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText())
                }
                .padding(.leading, 12)
                .padding(.trailing, 15)
                .frame(height: 44)
            }
            .buttonStyle(SoftButtonStyle(shape: Capsule()))
            .accessibilityLabel(Text("Calendar"))
            .accessibilityValue(Text("\(streak) day streak"))

            Spacer(minLength: 8)

            if !isPremium {
                Button {
                    Haptics.soft()
                    showPaywall = true
                } label: {
                    HStack(spacing: 5) {
                        IconView(.crown, size: 18)
                        Text("Go Premium")
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Theme.brandText)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                }
                .buttonStyle(SoftButtonStyle(shape: Capsule()))
                Spacer(minLength: 8)
            }

            HStack(spacing: 10) {
                Button { openFriends() } label: {
                    Image(friend.sittingAsset)
                        .resizable()
                        .scaledToFit()
                        .padding(7)
                        .frame(width: 50, height: 50)
                }
                .buttonStyle(SoftButtonStyle(shape: Circle()))
                .accessibilityLabel(Text("Friends"))

                Button { showSettings = true } label: {
                    IconView(.menu, size: 26)
                        .foregroundStyle(Theme.ink)
                        .frame(width: 46, height: 46)
                }
                .buttonStyle(SoftButtonStyle(shape: Circle()))
                .accessibilityLabel(Text("Settings"))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    /// The steps card: today's total, the goal, and a bar made of each activity's color.
    /// Kept small and see-through so the habitat behind it stays in view.
    private var header: some View {
        VStack(alignment: .leading, spacing: 9) {
            if goalReached {
                HStack(spacing: 8) {
                    Text(Self.cheer(for: .now))
                        .font(.rounded(22, .black))
                        .foregroundStyle(Theme.brandText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .transition(.scale.combined(with: .opacity))
                    Spacer(minLength: 0)
                    Button { showShareCard = true } label: {
                        HStack(spacing: 5) {
                            IconView(.share, size: 15)
                            Text("Share")
                        }
                        .font(.rounded(13, .heavy))
                        .foregroundStyle(Theme.brandText)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(Capsule().fill(Theme.brandTint))
                    }
                    .buttonStyle(SquishStyle())
                    .accessibilityLabel(Text("Share my day"))
                }
                HStack(spacing: 10) {
                    StepsBar(segments: fillSegments)
                    Text("\(totalSteps.formatted()) steps")
                        .font(.rounded(12, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .fixedSize()
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(totalSteps.formatted())
                        .font(.rounded(30, .black))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText(value: Double(totalSteps)))
                    Text("of \(goal.formatted()) steps")
                        .font(.rounded(13, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 6)
                    Text((Double(percent) / 100).formatted(.percent.precision(.fractionLength(0))))
                        .font(.rounded(13, .black))
                        .foregroundStyle(Theme.brandText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Theme.brandTint))
                        .contentTransition(.numericText())
                }
                HStack(spacing: 10) {
                    StepsBar(segments: fillSegments)
                    Text("\(max(goal - totalSteps, 0).formatted()) to go")
                        .font(.rounded(12, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .fixedSize()
                        .contentTransition(.numericText())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 300)
        .background { stepsCardBackground }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: totalSteps)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: goalReached)
    }

    @ViewBuilder
    private var stepsCardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if habitat != nil {
            // Frosted glass: the habitat shows through, softened, so the text stays easy to read.
            shape.fill(.ultraThinMaterial)
                .overlay(shape.fill(Color.white.opacity(0.36)))
                .overlay(shape.strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
                .shadow(color: Theme.shadow.opacity(0.12), radius: 10, y: 5)
        } else {
            shape.fill(Color.white)
                .shadow(color: Theme.shadow.opacity(0.08), radius: 10, y: 5)
        }
    }

    /// The friend is 348 points tall on most iPhones. On short screens (iPhone SE) it's smaller, so the
    /// activities and the Add button, about 370 points with the top bar and card, stay in view.
    private static func friendHeight(onScreen height: CGFloat) -> CGFloat {
        min(348, max(200, height - 370))
    }

    private var hero: some View {
        ZStack(alignment: .bottom) {
            // A soft shadow on the ground under the feet, so the friend stands in the scene.
            GroundShadow(strong: habitat != nil)
                .aspectRatio(236 / 30, contentMode: .fit)
                .containerRelativeFrame(.vertical) { height, _ in Self.friendHeight(onScreen: height) * 30 / 348 }
                .offset(y: 11)
            if pipRunning { SpeedLines().frame(height: 60).offset(y: -40) }
            PipFillView(segments: fillSegments, isRunning: pipRunning, revealColors: revealColors)
                .containerRelativeFrame(.vertical) { height, _ in Self.friendHeight(onScreen: height) }
                .stickerOutline(Theme.outline.opacity(0.9), width: 2.2)
                .shadow(color: .black.opacity(habitat == nil ? 0.04 : 0.12), radius: 6, y: 3)
                .scaleEffect(pipBounce ? 1.07 : 1, anchor: .bottom)
                .contentShape(Rectangle())
                .accessibilityElement()
                .accessibilityLabel(Text(friend.name))
                .accessibilityValue(Text("\(totalSteps.formatted()) steps · \(percent)% of your goal"))
                .accessibilityAddTraits(.isButton)
                .onTapGesture {
                    // Show Pip's real colors for 1.5 seconds, then back to the stripes.
                    Haptics.soft()
                    bounce()
                    revealID += 1
                    let id = revealID
                    revealColors = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        if id == revealID { revealColors = false }
                    }
                }
        }
        .padding(.horizontal, 30)
        .padding(.top, 20)
        .overlay(alignment: .top) {
            if motion.isRunning {
                Label("\(friend.name) is running with you!", systemImage: "bolt.fill")
                    .font(.rounded(13, .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Theme.runGreen))
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: motion.isRunning)
    }

    /// Swipeable row of the five activities, with the selected one snapped to the middle,
    /// and the add button for it underneath.
    private var addControls: some View {
        VStack(spacing: 14) {
            GeometryReader { geo in
                let itemWidth: CGFloat = 80
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(ActivityKind.allCases) { kind in
                            kindChip(kind)
                                .frame(width: itemWidth)
                                .id(kind)
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.horizontal, max((geo.size.width - itemWidth) / 2, 0), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $carouselKind, anchor: .center)
            }
            .frame(height: 104)

            Button {
                Haptics.tap()
                if isLocked(selectedKind) { showPaywall = true } else { showAdd = true }
            } label: {
                HStack(spacing: 8) {
                    if isLocked(selectedKind) { IconView(.lock, size: 21) } else { IconView(.plus, size: 18) }
                    Text(selectedKind.verb)
                }
                .contentTransition(.identity)
            }
            .buttonStyle(PillButtonStyle(color: selectedKind.color, textColor: Theme.ink))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: selectedKind)
        .onChange(of: carouselKind) { _, _ in Haptics.soft() }
    }

    private func kindChip(_ kind: ActivityKind) -> some View {
        let selected = selectedKind == kind
        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { carouselKind = kind }
        } label: {
            VStack(spacing: 5) {
                Image(systemName: kind.symbol)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(selected ? 0.85 : 0.6))
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(selected ? kind.color : kind.color.blended(with: .white, 0.4)))
                    // A white ring around each button, with a soft shadow, so it reads on any habitat.
                    .background(
                        Circle().fill(Color.white).padding(-3.5)
                            .shadow(color: Theme.shadow.opacity(selected ? 0.22 : 0.12),
                                    radius: selected ? 6 : 4, y: selected ? 4 : 2)
                    )
                    .overlay(alignment: .topTrailing) {
                        if isLocked(kind) { LockBadge(size: 20).offset(x: 6, y: -6) }
                    }
                Text(kind.title.uppercased())
                    .font(.rounded(9, .heavy))
                    .foregroundStyle(selected ? Theme.ink : .secondary)
                    .padding(.horizontal, habitat == nil ? 0 : 6)
                    .padding(.vertical, habitat == nil ? 0 : 3)
                    .background(Capsule().fill(Color.white.opacity(habitat == nil ? 0 : 0.85)))
            }
            .scaleEffect(selected ? 1.12 : 0.88)
            .opacity(selected ? 1 : 0.88)
            .padding(.vertical, 8)
        }
        .buttonStyle(SquishStyle())
    }

    private var weekStrip: some View {
        let days: [Date] = (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: .now) }
        return HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                let value = Double(total(on: day)) / Double(max(goal, 1))
                let isToday = calendar.isDateInToday(day)
                VStack(spacing: 6) {
                    Text(day.formatted(.dateTime.weekday(.narrow)))
                        .font(.rounded(12, .bold))
                        .foregroundStyle(isToday ? Theme.ink : .secondary)
                    ZStack {
                        if isToday {
                            // Today's ring is split into the colors of the activities done so far.
                            ActivityRing(segments: fillSegments, lineWidth: 5)
                        } else {
                            Circle().stroke(Theme.track, lineWidth: 5)
                            Circle()
                                .trim(from: 0, to: min(value, 1))
                                .stroke(Theme.sprint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        if value >= 1 {
                            IconView(.paw, size: 15)
                                .foregroundStyle(Theme.sprint)
                        }
                    }
                    .frame(width: 34, height: 34)
                    .animation(.spring(response: 0.8, dampingFraction: 0.8), value: value)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 10)
        .softCard(radius: 24)
        .padding(.horizontal, 20)
    }

    private var todayLog: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Today")
                .font(.rounded(20, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 4)

            if health.isConnected {
                logRow(icon: .heart, color: .white, title: String(localized: "Apple Health"),
                       detail: String(localized: "\(health.todaySteps.formatted()) steps"), trailing: String(localized: "Auto"))
            } else {
                Button {
                    Task { await health.requestAuthorization() }
                } label: {
                    logRow(icon: .heart, color: .white, title: String(localized: "Connect Apple Health"),
                           detail: String(localized: "Count your steps automatically"), trailing: "›")
                }
                .buttonStyle(SquishStyle())
            }

            ForEach(todayEntries) { entry in
                logRow(symbol: entry.kind.symbol, color: entry.kind.color, title: entry.kind.title,
                       detail: entry.detailText,
                       trailing: entry.date.formatted(date: .omitted, time: .shortened))
                    .contextMenu {
                        Button(role: .destructive) {
                            withAnimation { context.delete(entry) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            if todayEntries.isEmpty {
                Text("Walks and runs you add by hand show up here. Long-press one to delete it.")
                    .font(.rounded(13, .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
        }
        .padding(habitat == nil ? 0 : 12)
        .background {
            if habitat != nil {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Theme.background.opacity(0.9))
            }
        }
        .padding(.horizontal, habitat == nil ? 20 : 12)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: todayEntries.count)
    }

    private func logRow(symbol: String = "", icon: AppIcon? = nil, color: Color, title: String, detail: String, trailing: String) -> some View {
        HStack(spacing: 12) {
            Group {
                if let icon {
                    IconView(icon, size: 24)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink.opacity(0.75))
                }
            }
            .frame(width: 38, height: 38)
            .background(Circle().fill(icon == nil ? color.opacity(0.6) : color))
            .overlay(Circle().stroke(Theme.lip, lineWidth: icon == nil ? 0 : 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
                Text(detail).font(.rounded(13, .medium)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(trailing).font(.rounded(13, .semibold)).foregroundStyle(.secondary)
        }
        .padding(12)
        .softCard(radius: 18)
    }

    // MARK: Actions

    private func log(_ entry: ActivityEntry) {
        context.insert(entry)
        // Let the sheet close, then Pip runs in place for a couple of seconds while the fill rises.
        runBurstID += 1
        let id = runBurstID
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            runBurst = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
            checkUnlocks()   // the first activity after onboarding unlocks the Pond
            guard id == runBurstID else { return }   // a newer add keeps her running
            runBurst = false
            bounce()
        }
    }

    private func bounce() {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { pipBounce = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { pipBounce = false }
        }
    }

    static func cheer(for date: Date) -> String {
        switch Calendar.current.component(.weekday, from: date) {
        case 1: String(localized: "Sprinty Sunday!")
        case 2: String(localized: "Marvelous Monday!")
        case 3: String(localized: "Turbo Tuesday!")
        case 4: String(localized: "Wild Wednesday!")
        case 5: String(localized: "Thunder Thursday!")
        case 6: String(localized: "Fast Friday!")
        default: String(localized: "Speedy Saturday!")
        }
    }
}

/// Horizontal streaks that whoosh past while Pip runs.
struct SpeedLines: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                for i in 0..<7 {
                    let seed = Double(i) * 0.83
                    let len = 30 + (seed * 37).truncatingRemainder(dividingBy: 40)
                    let span = Double(size.width) + len
                    let x = span - (t * 420 + seed * 300).truncatingRemainder(dividingBy: span)
                    let y = Double(size.height) * (0.15 + (seed * 0.61).truncatingRemainder(dividingBy: 0.8))
                    var line = Path()
                    line.move(to: CGPoint(x: x, y: y))
                    line.addLine(to: CGPoint(x: x + len, y: y))
                    ctx.stroke(line, with: .color(Theme.spot.opacity(0.25)),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
        }
    }
}

/// An unlock screen waiting to be shown.
enum Reveal: Identifiable, Equatable {
    case friend(Friend)
    case habitat(Habitat)

    var id: String {
        switch self {
        case .friend(let f): "friend-\(f.rawValue)"
        case .habitat(let h): "habitat-\(h.rawValue)"
        }
    }
}
