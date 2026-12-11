import Foundation
import CoreMotion
import Observation

/// Decides when Pip should run along with the user.
///
/// Two sources:
/// 1. A fast "is the phone moving hard?" check on the motion sensor (running with the phone, or shaking it).
///    It starts Pip in about a quarter second, stops her about half a second after you stop, and needs no permission prompt. Only used while the app is open.
/// 2. iOS's activity classifier (Motion & Fitness). It is slow (it can take 10–30+ seconds of real
///    running to say "running") and ignores shakes, but it is a good confirmation for longer runs.
@Observable
final class MotionManager {
    @ObservationIgnored private let activityManager = CMMotionActivityManager()
    @ObservationIgnored private let sensor = CMMotionManager()
    @ObservationIgnored private var activityStarted = false

    // Sensor smoothing state (not shown in the UI, so not observed).
    @ObservationIgnored private var energy: Double = 0
    @ObservationIgnored private var vigorousSince: Date?
    @ObservationIgnored private var lastVigorous: Date = .distantPast

    private var activityRunning = false
    private var movingHard = false

    /// True while Pip should run in place.
    var isRunning: Bool { activityRunning || movingHard }
    var isWalking = false

    var isAvailable: Bool { CMMotionActivityManager.isActivityAvailable() }

    // Tuning, in g (1 g = gravity). Brisk walking with the phone in hand averages about 0.2–0.3 g;
    // running or shaking is well above 0.5 g.
    private let energyThreshold = 0.45
    /// How long the movement must last before Pip runs (filters out single bumps and taps).
    private let secondsToStart = 0.15
    /// How long Pip keeps running after the movement drops. Just long enough to bridge the gap between strides.
    private let secondsToStop = 0.35

    /// Starts both detectors. The first call shows the Motion & Fitness permission prompt.
    func start() {
        startSensor()
        guard isAvailable, !activityStarted else { return }
        activityStarted = true
        activityManager.startActivityUpdates(to: OperationQueue()) { [weak self] activity in
            guard let activity else { return }
            let confident = activity.confidence != .low
            let running = activity.running && confident
            let walking = activity.walking && confident
            DispatchQueue.main.async {
                self?.activityRunning = running
                self?.isWalking = walking
            }
        }
    }

    /// Call when the app leaves the screen: the sensor check only makes sense while Pip is visible.
    func pauseSensor() {
        sensor.stopDeviceMotionUpdates()
        energy = 0
        vigorousSince = nil
        movingHard = false
    }

    func stop() {
        pauseSensor()
        activityManager.stopActivityUpdates()
        activityStarted = false
        activityRunning = false
        isWalking = false
    }

    private func startSensor() {
        guard sensor.isDeviceMotionAvailable, !sensor.isDeviceMotionActive else { return }
        sensor.deviceMotionUpdateInterval = 1.0 / 30.0
        sensor.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let a = motion?.userAcceleration else { return }
            self.handle(magnitude: (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot())
        }
    }

    private func handle(magnitude: Double) {
        // Smooth out single bumps so a tap or a set-down doesn't count.
        // Rise slowly (same sensitivity as before) but fall fast, so Pip stops soon after you do.
        let alpha = magnitude > energy ? 0.1 : 0.25
        energy = energy * (1 - alpha) + magnitude * alpha
        let now = Date()

        if energy > energyThreshold {
            lastVigorous = now
            if vigorousSince == nil { vigorousSince = now }
        } else if now.timeIntervalSince(lastVigorous) > secondsToStop {
            vigorousSince = nil
        }

        let hard = vigorousSince.map { now.timeIntervalSince($0) >= secondsToStart } ?? false
        if hard != movingHard { movingHard = hard }
    }
}
