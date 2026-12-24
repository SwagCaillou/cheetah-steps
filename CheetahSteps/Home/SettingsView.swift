import SwiftUI
import StoreKit

/// Settings menu: big cards at the top (Premium, daily goal, reminders), then rows with little
/// colored icons. Opens full screen from the menu button on the home screen.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(HealthKitManager.self) private var health
    @Environment(PremiumStore.self) private var store
    @AppStorage(Keys.dailyGoal) private var goal = GoalCalculator.commonGoal
    @AppStorage(Keys.distanceUnit) private var unitRaw = DistanceUnit.miles.rawValue
    @AppStorage(Keys.remindersOn) private var remindersOn = false
    @AppStorage(Keys.soundsOn) private var soundsOn = true
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = true
    @AppStorage(Keys.isPremium) private var isPremium = false
    @AppStorage(Keys.premiumOverride) private var premiumOverride = ""
    @AppStorage(Keys.testStage) private var testStage = 0
    @AppStorage(Keys.unlockedHabitats) private var unlockedHabitats = ""
    @AppStorage(Keys.selectedHabitat) private var selectedHabitat = ""
    @AppStorage(Keys.friendJoined) private var friendJoined = false
    @AppStorage(Keys.onboardedAt) private var onboardedAt = 0.0
    @AppStorage(Keys.askedForReview) private var askedForReview = false
    @AppStorage(Keys.askedForInvite) private var askedForInvite = false
    @Environment(\.requestReview) private var requestReview
    @Environment(\.openURL) private var openURL

    @State private var showPaywall = false
    @State private var showGoal = false
    @State private var showWatch = false
    @State private var showPrivacy = false
    @State private var showManage = false
    @State private var showLanguage = false
    @State private var showShare = false
    @State private var showInviteCode = false
    @State private var showUnits = false
    @State private var showDeal = false
    @State private var restoreNote: String?

    private var unit: DistanceUnit { DistanceUnit(rawValue: unitRaw) ?? .miles }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(SoftButtonStyle(shape: Circle()))
                .accessibilityLabel("Back")
                Spacer()
                Text("Settings")
                    .font(.rounded(17, .heavy))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Color.clear.frame(width: 38, height: 38)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 6)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    premiumCard
                    goalCard
                    if showsJungleCard { jungleCard }
                    remindersCard

                    group {
                        Button { showUnits = true } label: {
                            menuRow(icon: "ruler.fill", tint: ActivityKind.running.color, title: String(localized: "Distance units")) {
                                trailingText(unit.short)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        menuRow(icon: "speaker.wave.2.fill", tint: ActivityKind.dancing.color, title: String(localized: "Sounds"),
                                subtitle: String(localized: "Ta-da when you add an activity")) {
                            Toggle("", isOn: $soundsOn).labelsHidden().tint(Theme.sprint)
                        }
                        divider
                        Button {
                            if !health.isConnected { Task { await health.requestAuthorization() } }
                        } label: {
                            menuRow(icon: "heart.fill", tint: Color(red: 0.98, green: 0.62, blue: 0.66), title: String(localized: "Apple Health"),
                                    subtitle: health.isConnected ? String(localized: "Steps sync automatically") : nil) {
                                trailingText(health.isConnected ? String(localized: "Connected") : String(localized: "Connect"), chevron: !health.isConnected)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Button { showWatch = true } label: {
                            menuRow(icon: "applewatch", tint: Theme.lilac, title: String(localized: "Apple Watch")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Button { showLanguage = true } label: {
                            menuRow(icon: "globe", tint: Color(red: 0.62, green: 0.82, blue: 0.95), title: String(localized: "Language")) {
                                trailingText(AppLanguage.shownName, chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                    }

                    group {
                        Button { Task { await restore() } } label: {
                            menuRow(icon: "arrow.clockwise", tint: ActivityKind.cycling.color, title: String(localized: "Restore purchases"),
                                    subtitle: restoreNote) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        if store.hasActiveSubscription {
                            divider
                            Button { showManage = true } label: {
                                menuRow(icon: "creditcard.fill", tint: ActivityKind.swimming.color, title: String(localized: "Manage subscription")) {
                                    trailingText("", chevron: true)
                                }
                            }
                            .buttonStyle(TapAreaStyle())
                        }
                        divider
                        Button { showPrivacy = true } label: {
                            menuRow(icon: "hand.raised.fill", tint: ActivityKind.swimming.color, title: String(localized: "Privacy")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                            menuRow(icon: "doc.text.fill", tint: Theme.gold, title: String(localized: "Terms of use")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                    }

                    group {
                        Button { rateApp() } label: {
                            menuRow(icon: "star.fill", tint: Theme.gold, title: String(localized: "Rate on the App Store")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Button { showShare = true } label: {
                            menuRow(icon: "heart.circle.fill", tint: Theme.sprint, title: String(localized: "Invite a friend"),
                                    subtitle: friendJoined ? nil : String(localized: "Unlocks the Jungle when they join")) {
                                trailingText(Invites.myCode, chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Button { showInviteCode = true } label: {
                            menuRow(icon: "ticket.fill", tint: ActivityKind.running.color, title: String(localized: "Enter invite code")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                        divider
                        Button {
                            dismiss()
                            hasOnboarded = false
                        } label: {
                            menuRow(icon: "pawprint.fill", tint: Theme.goldDeep, title: String(localized: "Replay onboarding")) {
                                trailingText("", chevron: true)
                            }
                        }
                        .buttonStyle(TapAreaStyle())
                    }

                    // Only in Simulator builds and TestFlight builds made with "Include testing switches".
                    if BuildFlags.testingTools { testingGroup }

                    Text("Cheetah Steps \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .font(.rounded(12, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.3))
                        .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .paywallCover(isPresented: $showPaywall)
        .sheet(isPresented: $showGoal) {
            GoalEditView()
                .presentationDetents([.height(430)])
                .presentationCornerRadius(34)
        }
        .sheet(isPresented: $showWatch) {
            WatchInfoView()
                .presentationDetents([.medium])
                .presentationCornerRadius(34)
        }
        .sheet(isPresented: $showPrivacy) { PrivacyNoteView() }
        .shareAppSheet(isPresented: $showShare)
        .sheet(isPresented: $showInviteCode) {
            InviteCodeView()
                .presentationDetents([.height(520)])
                .presentationCornerRadius(34)
        }
        .sheet(isPresented: $showUnits) {
            UnitSheet(current: unit) { picked in
                unitRaw = picked.rawValue
                showUnits = false
            }
        }
        .fullScreenCover(isPresented: $showLanguage) { LanguageView() }
        .manageSubscriptionsSheet(isPresented: $showManage)
    }

    // MARK: Big cards

    private var premiumCard: some View {
        Button {
            if !isPremium { showPaywall = true }
        } label: {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isPremium ? String(localized: "You're Premium!") : String(localized: "Unlock everything"))
                        .font(.rounded(22, .heavy))
                        .foregroundStyle(.white)
                    Text(isPremium ? String(localized: "Thanks for helping Pip grow. Every friend, habitat and tip is yours.")
                                   : String(localized: "Every activity, friend, habitat and tip."))
                        .font(.rounded(13, .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                    if !isPremium {
                        Text("Go Premium")
                            .font(.rounded(14, .heavy))
                            .foregroundStyle(Theme.sprint)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(.white))
                            .padding(.top, 6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image("PipSitting")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 104)
                    .stickerOutline(.white, width: 2.5)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: isPremium ? [Color(red: 0.45, green: 0.78, blue: 0.5), Theme.runGreen]
                                                           : [Theme.savannaTop, Theme.savannaBottom],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
        }
        .buttonStyle(SquishStyle())
    }

    private var goalCard: some View {
        Button { showGoal = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(goal.formatted()) steps")
                        .font(.rounded(30, .heavy))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText(value: Double(goal)))
                    Text("Daily goal")
                        .font(.rounded(15, .heavy))
                        .foregroundStyle(Theme.ink.opacity(0.8))
                    Text("Change it, or work it out again from your age, activity and focus")
                        .font(.rounded(12, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "flag.checkered")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(ActivityKind.walking.color))
            }
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(red: 1, green: 0.96, blue: 0.86)))
        }
        .buttonStyle(SquishStyle())
    }

    /// The Jungle card stays until the Jungle is unlocked (by a friend joining, for free or Premium members alike).
    private var showsJungleCard: Bool {
        !friendJoined && !unlockedHabitats.split(separator: ",").contains(Substring(Habitat.jungle.rawValue))
    }

    /// A reminder that inviting a friend unlocks the Jungle. Tapping it opens the share sheet with the invite link.
    private var jungleCard: some View {
        Button { showShare = true } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("Unlock the Jungle")
                    .font(.rounded(20, .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: 226, alignment: .leading)
                // Narrower than the title: Pip peeks out on the right from here down.
                Text("Invite a friend. When they join, it's yours to keep for free.")
                    .font(.rounded(12.5, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 190, alignment: .leading)
                Spacer(minLength: 8)
                HStack(spacing: 7) {
                    IconView(.share, size: 17)
                    Text("Invite a friend")
                        .font(.rounded(14, .heavy))
                        .lineLimit(1)
                }
                .foregroundStyle(Self.jungleGreen)
                .padding(.horizontal, 15)
                .padding(.vertical, 9)
                .background {
                    Capsule().fill(Self.jungleLip).offset(y: 2.5)
                    Capsule().fill(.white)
                }
                .padding(.bottom, 2.5)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 20)
            .padding(.top, 21)
            .padding(.bottom, 15)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .background {
                // The canopy and Pip keep their size when longer words make the card taller.
                LinearGradient(stops: [.init(color: Color(red: 0.11, green: 0.43, blue: 0.25), location: 0),
                                       .init(color: Color(red: 0.14, green: 0.51, blue: 0.29), location: 0.5),
                                       .init(color: Color(red: 0.34, green: 0.72, blue: 0.48), location: 1)],
                               startPoint: UnitPoint(x: 0, y: 0.4), endPoint: UnitPoint(x: 1, y: 0.6))
                    .overlay(alignment: .bottomTrailing) {
                        Image("JungleCardPip").resizable().frame(width: 165, height: 162)
                    }
                    .overlay(alignment: .topTrailing) {
                        Image("JungleCardTop").resizable().frame(width: 430, height: 60)
                    }
                    .allowsHitTesting(false)   // the pictures reach past the card's edges; taps shouldn't
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(SquishStyle())
    }

    private static let jungleGreen = Color(red: 0.12, green: 0.42, blue: 0.24)
    private static let jungleLip = Color(red: 0.81, green: 0.89, blue: 0.81)

    private var remindersCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Reminders")
                    .font(.rounded(20, .heavy))
                    .foregroundStyle(Theme.ink)
                Text("Gentle nudges from Pip at 11 AM, 3 PM and 7 PM")
                    .font(.rounded(12, .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(
                get: { remindersOn },
                set: { on in
                    if on { Task { remindersOn = await ReminderScheduler.requestAndSchedule() } }
                    else { ReminderScheduler.cancel() }
                }))
            .labelsHidden()
            .tint(Theme.sprint)
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(red: 0.89, green: 0.95, blue: 0.98)))
    }

    // MARK: Rows

    private func group<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.card))
    }

    private var divider: some View {
        Rectangle().fill(Theme.ink.opacity(0.06)).frame(height: 1).padding(.leading, 48)
    }

    private func menuRow<Trailing: View>(icon: String, tint: Color, title: String, subtitle: String? = nil,
                                         @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tint))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.rounded(15, .bold))
                    .foregroundStyle(Theme.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(.rounded(12, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.45))
                }
            }
            Spacer(minLength: 6)
            trailing()
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private func trailingText(_ text: String, chevron: Bool = true) -> some View {
        HStack(spacing: 6) {
            if !text.isEmpty {
                Text(text).font(.rounded(14, .bold)).foregroundStyle(Theme.ink.opacity(0.45))
            }
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.3))
            }
        }
    }

    // MARK: Testing (never shown in App Store builds: see BuildFlags)

    private var testingGroup: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TESTING (BETA ONLY)")
                .font(.rounded(12, .heavy))
                .foregroundStyle(Theme.ink.opacity(0.4))
                .padding(.leading, 6)
            group {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Premium").font(.rounded(15, .bold)).foregroundStyle(Theme.ink)
                    Picker("Premium", selection: $premiumOverride) {
                        Text("Real").tag("")
                        Text("Pretend free").tag("free")
                        Text("Pretend Premium").tag("premium")
                    }
                    .pickerStyle(.segmented)
                    Text("\"Real\" uses what you bought in TestFlight (test purchases are free).")
                        .font(.rounded(11, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.45))
                }
                .padding(.vertical, 12)
                divider
                Stepper(value: $testStage, in: 0...Habitat.allCases.count) {
                    Text("Pretend habitats earned: \(testStage) of \(Habitat.allCases.count)")
                        .font(.rounded(14, .bold))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.vertical, 10)
                divider
                Button("Lock all habitats again") {
                    testStage = 0
                    unlockedHabitats = ""
                    selectedHabitat = ""
                    // Pond comes back with the next activity you add; the Jungle with the next friend check.
                    onboardedAt = Date.now.timeIntervalSince1970
                    friendJoined = false
                    // And the rating and invite popups can show again.
                    askedForReview = false
                    askedForInvite = false
                }
                .font(.rounded(14, .bold))
                .foregroundStyle(Theme.sprint)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                divider
                VStack(alignment: .leading, spacing: 4) {
                    Button { showDeal = true } label: { Text(verbatim: "Show Pip's deal now") }
                        .font(.rounded(14, .bold))
                        .foregroundStyle(Theme.sprint)
                    let next = SaleOffer.nextDate.formatted(date: .abbreviated, time: .omitted)
                    Text(verbatim: "Free members get this popup every 3 to 5 days. Next one: from \(next).")
                        .font(.rounded(11, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.45))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
            }
        }
        .onChange(of: premiumOverride) { _, _ in store.apply() }
        .sheet(isPresented: $showDeal) { SaleOfferView() }
    }

    /// Opens the App Store's review page. Until the app's App Store number is filled in,
    /// it falls back to Apple's in-app rating box.
    private func rateApp() {
        if let link = Invites.reviewLink { openURL(link) } else { requestReview() }
    }

    private func restore() async {
        restoreNote = String(localized: "Checking...")
        restoreNote = await store.restore() ? String(localized: "Premium restored") : String(localized: "No purchase found")
    }
}

/// Daily goal: change it by 500 steps, or work it out again from the onboarding answers.
struct GoalEditView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Keys.dailyGoal) private var goal = GoalCalculator.commonGoal
    @AppStorage(Keys.ageGroup) private var ageRaw = ""
    @AppStorage(Keys.activityLevel) private var activityRaw = ""
    @AppStorage(Keys.mainFocus) private var focusRaw = ""

    private var recommended: Int {
        GoalCalculator.recommended(age: AgeGroup(rawValue: ageRaw), activity: ActivityLevel(rawValue: activityRaw),
                                   focus: MainFocus(rawValue: focusRaw))
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Daily goal")
                .font(.rounded(24, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.top, 30)
            HStack(spacing: 22) {
                stepButton("minus") { goal = max(1000, goal - 500) }
                Text(goal.formatted())
                    .font(.rounded(44, .heavy))
                    .foregroundStyle(Theme.sprint)
                    .contentTransition(.numericText(value: Double(goal)))
                    .frame(minWidth: 150)
                stepButton("plus") { goal = min(40000, goal + 500) }
            }
            Text("steps a day")
                .font(.rounded(15, .bold))
                .foregroundStyle(Theme.ink.opacity(0.5))
            Button {
                Haptics.soft()
                withAnimation { goal = recommended }
            } label: {
                Text("Use recommended: \(recommended.formatted())")
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Theme.sprint)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Theme.sprint.opacity(0.12)))
            }
            .buttonStyle(SquishStyle())
            Spacer(minLength: 0)
            Button { dismiss() } label: { Text("Done").frame(maxWidth: .infinity) }
                .buttonStyle(PillButtonStyle())
                .padding(.horizontal, 28)
                .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: goal)
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.soft()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Theme.card))
        }
        .buttonStyle(SquishStyle())
    }
}

/// What the Apple Watch app does and how to get it.
struct WatchInfoView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "applewatch")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .frame(width: 54, height: 54)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.lilac))
                Text("Pip on your wrist")
                    .font(.rounded(24, .heavy))
                    .foregroundStyle(Theme.ink)
            }
            .padding(.top, 28)
            Text("See Pip fill up as you move, add activities with the Digital Crown, and put Pip on your watch face.")
            Text("To install it, open the Watch app on your iPhone, scroll to Available Apps, and tap Install next to Cheetah Steps.")
            Text("Adding from your wrist, the watch face badge and the goal cheer are part of Premium.")
                .foregroundStyle(Theme.ink.opacity(0.5))
            Spacer(minLength: 0)
        }
        .font(.rounded(15, .semibold))
        .foregroundStyle(Theme.ink.opacity(0.8))
        .padding(.horizontal, 26)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.background.ignoresSafeArea())
    }
}
