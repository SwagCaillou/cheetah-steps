import Foundation
import CoreMotion
import Observation

/// Watches Core Motion's activity classifier so Pip can run along while the user is running.
@Observable
final class MotionManager {
    private let activityManager = CMMotionActivityManager()
    private var started = false

    var isRunning = false
    var isWalking = false

    var isAvailable: Bool { CMMotionActivityManager.isActivityAvailable() }

    /// The first call shows the Motion & Fitness permission prompt.
    func start() {
        guard isAvailable, !started else { return }
        started = true
        activityManager.startActivityUpdates(to: OperationQueue()) { [weak self] activity in
            guard let activity else { return }
            let confident = activity.confidence != .low
            let running = activity.running && confident
            let walking = activity.walking && confident
            DispatchQueue.main.async {
                self?.isRunning = running
                self?.isWalking = walking
            }
        }
    }

    func stop() {
        activityManager.stopActivityUpdates()
        started = false
        isRunning = false
        isWalking = false
    }
}
