import SwiftUI
import SwiftData

@main
struct CheetahStepsApp: App {
    @State private var health = HealthKitManager()
    @State private var motion = MotionManager()
    @State private var watchSync = WatchSync()
    @State private var premium: PremiumStore
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = false

    init() {
        // Screenshot settings must be in place before the store reads them.
        Demo.prepare()
        _premium = State(initialValue: PremiumStore())
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if Demo.shot.hasPrefix("widgets") {
                    WidgetGalleryView(shot: Demo.shot)
                } else if Demo.shot == "polishStory" {
                    StoryShot()
                } else if hasOnboarded {
                    HomeView()
                        .transition(.opacity.combined(with: .scale(scale: 1.04)))
                } else {
                    OnboardingFlow()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.5), value: hasOnboarded)
            .onAppear { Demo.markReady() }
            .environment(health)
            .environment(motion)
            .environment(watchSync)
            .environment(premium)
            .tint(Theme.sprint)
            .preferredColorScheme(.light)
        }
        .modelContainer(Demo.isOn ? Demo.container : Self.container)
    }

    private static let container: ModelContainer = {
        // Keep the activity log on this iPhone, in the same place as always. Without this, SwiftData
        // sees the app's iCloud and App Group settings and tries to sync to iCloud (which crashes on
        // launch) or moves the log into the App Group (which would hide earlier activities).
        let config = ModelConfiguration(groupContainer: .none, cloudKitDatabase: .none)
        if let container = try? ModelContainer(for: ActivityEntry.self, configurations: config) { return container }
        // Never crash on launch: if the saved log can't be opened, run with an empty one for now
        // (the saved file is left untouched, so the next launch tries it again).
        let fallback = ModelConfiguration(isStoredInMemoryOnly: true, groupContainer: .none, cloudKitDatabase: .none)
        return try! ModelContainer(for: ActivityEntry.self, configurations: fallback)
    }()
}

/// Screenshot mode for the build robot: launched with "-shot paywall", "-shot homeFree" and so on.
/// Uses throwaway data and skips Apple Health, motion and reminder prompts. Never on in normal use.
enum Demo {
    static let shot = UserDefaults.standard.string(forKey: "shot") ?? ""
    static var isOn: Bool { !shot.isEmpty }
    /// For films: "-slowMotion 15" makes the golden ticket move 15 times slower. The build robot's Mac only
    /// draws a few pictures a second, but sped up again afterwards they make a smooth film.
    static let slowMotion = max(UserDefaults.standard.double(forKey: "slowMotion"), 1)

    /// Sets up the saved settings each screenshot needs, before any screen reads them.
    static func prepare() {
        guard isOn else { return }
        let d = UserDefaults.standard
        let onboardingShots = ["welcome", "firstSteps", "health", "reminders", "goalCalculator", "benefits", "loading",
                               "paywall", "paywallTrial", "paywallFeatures"]
        d.set(!onboardingShots.contains(shot), forKey: Keys.hasOnboarded)
        let premiumShots = ["homePremium", "settingsPremium"]
        d.set(premiumShots.contains(shot) || isStore || isPolish ? "premium" : "free", forKey: Keys.premiumOverride)
        d.set(shot == "shareFree" ? 3000 : 8000, forKey: Keys.dailyGoal)   // 3000: the free walk reaches the goal
        d.set(true, forKey: Keys.terryUnlocked)
        d.set(true, forKey: Keys.terrySeen)
        d.set(Friend.pip.rawValue, forKey: Keys.selectedFriend)
        d.set(shot == "friendsFree" ? "pond,savanna" : "", forKey: Keys.unlockedHabitats)
        d.set("", forKey: Keys.selectedHabitat)
        if isStore || isPolish {
            // App Store pictures: a Premium member a few weeks in, with habitats earned.
            d.set("pond,savanna,beach,jungle", forKey: Keys.unlockedHabitats)
            let habitat = ["storeTerry": "jungle", "storeHabitats": "beach"][shot] ?? "savanna"
            d.set(habitat, forKey: Keys.selectedHabitat)
            if shot == "storeTerry" { d.set(Friend.terry.rawValue, forKey: Keys.selectedFriend) }
        }
        d.set(true, forKey: Keys.askedForReview)
        d.set(false, forKey: Keys.friendJoined)
        d.set(DistanceUnit.miles.rawValue, forKey: Keys.distanceUnit)
        // Skip today's share card and unlock screens so they don't cover the picture.
        let c = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        d.set("\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)", forKey: Keys.lastCelebratedDay)
    }

    /// Tells the build robot that the first screen is up: it waits for this file before taking a picture.
    static func markReady() {
        guard isOn else { return }
        FileManager.default.createFile(atPath: NSTemporaryDirectory() + "shot-ready", contents: nil)
    }

    /// Shots for the App Store page ("-shot storeHome" and so on), taken by the Store screenshots workflow.
    static var isStore: Bool { shot.hasPrefix("store") }
    /// Design check shots ("-shot polishHome" and so on): the same Premium member as the store shots.
    static var isPolish: Bool { shot.hasPrefix("polish") }

    /// In-memory data with one walk so Pip isn't empty (App Store shots get a few weeks of activity).
    @MainActor static let container: ModelContainer = {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, groupContainer: .none, cloudKitDatabase: .none)
        let container = try! ModelContainer(for: ActivityEntry.self, configurations: config)
        let cal = Calendar.current
        let hourAgo = cal.date(byAdding: .hour, value: -1, to: .now) ?? .now
        var count = 0
        guard isStore || isPolish else {
            container.mainContext.insert(ActivityEntry(kind: .walking, amount: 32, unit: .miles, date: hourAgo))
            return container
        }
        @MainActor func add(_ kind: ActivityKind, _ amount: Double, daysAgo: Int) {
            count += 1
            // Friendly times of day: 8:10 AM, 12:35 PM, 5:00 PM, 7:25 PM...
            let day = cal.date(byAdding: .day, value: -daysAgo, to: cal.startOfDay(for: .now)) ?? .now
            let time = day.addingTimeInterval(Double(8 * 3600 + (count % 4) * 16500 + 600))
            container.mainContext.insert(ActivityEntry(kind: kind, amount: amount, unit: .miles, date: time))
        }
        // Today: a mix of activities, so Pip shows several colored stripes.
        add(.walking, 35, daysAgo: 0)
        add(.running, 1.2, daysAgo: 0)
        add(.cycling, 10, daysAgo: 0)
        if ["storeShare", "storeTerry", "polishGoal", "polishShare"].contains(shot) { add(.dancing, 20, daysAgo: 0) }
        if shot == "polishShare" { add(.swimming, 10, daysAgo: 0) }   // all five, the fullest share card
        // The weeks before: goal reached most days, with a couple of short days.
        let mins: [Double] = [62, 88, 75, 95, 84, 82, 90, 70, 86, 78, 92, 66, 84, 79, 88, 35, 80, 91, 73, 85, 87, 94, 60, 83, 90]
        for (i, m) in mins.enumerated() {
            let daysAgo = i + 1
            add(.walking, m, daysAgo: daysAgo)
            switch daysAgo % 4 {
            case 0: add(.running, 1.5, daysAgo: daysAgo)
            case 1: add(.cycling, 15, daysAgo: daysAgo)
            case 2: add(.swimming, 12, daysAgo: daysAgo)
            default: add(.dancing, 15, daysAgo: daysAgo)
            }
        }
        return container
    }()
}

/// What kind of build this is.
enum BuildFlags {
    /// The "Testing (beta only)" switches in Settings (pretend Premium, pretend habitats).
    /// On in Simulator (debug) builds, and in TestFlight builds only when the TestFlight workflow is
    /// run with "Include testing switches" ticked. Off in every build meant for the App Store.
    #if DEBUG || BETA_TOOLS
    static let testingTools = true
    #else
    static let testingTools = false
    #endif
}

/// UserDefaults keys shared across the app.
enum Keys {
    static let hasOnboarded = "hasOnboarded"
    /// When onboarding was last finished (seconds since 1970). The practice activity logged during
    /// onboarding doesn't count for the Pond; only activities added after this moment do.
    static let onboardedAt = "onboardedAt"
    static let dailyGoal = "dailyGoal"
    static let distanceUnit = "distanceUnit"
    static let healthConnected = "healthConnected"
    static let remindersOn = "remindersOn"
    static let soundsOn = "soundsOn"
    static let lastCelebratedDay = "lastCelebratedDay"
    static let selectedFriend = "selectedFriend"
    static let terryUnlocked = "terryUnlocked"
    static let terrySeen = "terrySeen"
    static let testStage = "testStage"
    static let selectedHabitat = "selectedHabitat"
    static let unlockedHabitats = "unlockedHabitats"
    static let readTips = "readTips"
    /// Saved by PremiumStore from Apple's answer. Read it anywhere; only PremiumStore writes it.
    static let isPremium = "isPremium"
    /// Beta-only test switch: "" = real purchases, "free" or "premium" = pretend. Remove before release.
    static let premiumOverride = "premiumOverride"
    /// Language picked in Settings › Language ("" or missing = follow the iPhone).
    static let appLanguage = "appLanguage"
    static let ageGroup = "ageGroup"
    static let activityLevel = "activityLevel"
    static let mainFocus = "mainFocus"
    /// Our "Enjoying Cheetah Steps?" popup has been shown (once, after the Pond celebration closes,
    /// or on the next visit if the app was closed before it could show).
    static let askedForReview = "askedForReview"
    /// The "Unlock the Jungle" invite popup has been shown on its own (once, after a couple of goal days).
    static let askedForInvite = "askedForInvite"
    /// When Pip's deal may pop up next for free members (seconds since 1970). See SaleOffer.
    static let nextDealAt = "nextDealAt"
    /// Your own invite code (PIP-XXXX), and whether a friend joined with it (unlocks the Jungle).
    static let inviteCode = "inviteCode"
    static let friendJoined = "friendJoined"
    /// The friend's code you typed in, if any (only one per person).
    static let redeemedCode = "redeemedCode"
    /// A pasted code that couldn't reach iCloud yet; tried again on later opens.
    static let pendingInvite = "pendingInvite"
}
