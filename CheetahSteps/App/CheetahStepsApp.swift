import SwiftUI
import SwiftData

@main
struct CheetahStepsApp: App {
    @State private var health = HealthKitManager()
    @State private var motion = MotionManager()
    @State private var watchSync = WatchSync()
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasOnboarded {
                    HomeView()
                        .transition(.opacity.combined(with: .scale(scale: 1.04)))
                } else {
                    OnboardingFlow()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.5), value: hasOnboarded)
            .environment(health)
            .environment(motion)
            .environment(watchSync)
            .tint(Theme.sprint)
            .preferredColorScheme(.light)
        }
        .modelContainer(for: ActivityEntry.self)
    }
}

/// UserDefaults keys shared across the app.
enum Keys {
    static let hasOnboarded = "hasOnboarded"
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
    /// Placeholder until real purchases exist. Free users will see 1 daily tip and no "View all".
    static let isPremium = "isPremium"
    static let ageGroup = "ageGroup"
    static let activityLevel = "activityLevel"
    static let mainFocus = "mainFocus"
}
