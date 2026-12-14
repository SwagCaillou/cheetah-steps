import SwiftUI

@main
struct CheetahStepsWatchApp: App {
    @State private var store = WatchStore()

    var body: some Scene {
        WindowGroup {
            WatchHomeView()
                .environment(store)
                .tint(WatchTheme.orange)
        }
    }
}

enum WatchTheme {
    static let orange = Color(hex: 0xFF8C29)
    /// Pip's grey before any activity, same as on the iPhone.
    static let silhouette = Color(red: 0.92, green: 0.92, blue: 0.93)
}
