import Foundation
import HealthKit
import Observation
import SwiftUI
import WatchConnectivity
import WatchKit
import WidgetKit

/// Everything the watch app shows: today's numbers from the iPhone, the watch's own Apple Health
/// steps, and activities added on the watch that the iPhone hasn't confirmed yet.
@Observable
final class WatchStore: NSObject, WCSessionDelegate {
    /// The latest numbers from the iPhone (kept between launches).
    private(set) var snapshot: WatchSnapshot?
    /// Steps Apple Health on the watch counted today.
    private(set) var watchHealthSteps = 0
    /// Activities added here, waiting until the iPhone says it saved them.
    private(set) var pending: [WatchEntry] = []
    /// Pip runs in place for a moment after each add.
    private(set) var runBurst = false
    /// The goal cheer is showing.
    var showCheer = false
    /// Screenshot mode set by the build robot ("-demo home", "-demo add" and so on). Empty normally.
    let demo: String

    @ObservationIgnored private let health = HKHealthStore()
    @ObservationIgnored private var burstID = 0

    private static let snapshotKey = "watchSnapshot"
    private static let pendingKey = "watchPending"
    private static let cheerDayKey = "lastCheerDay"

    override init() {
        demo = UserDefaults.standard.string(forKey: "demo") ?? ""
        super.init()
        if demo.isEmpty {
            snapshot = Self.load(WatchSnapshot.self, key: Self.snapshotKey)
            pending = Self.load([WatchEntry].self, key: Self.pendingKey) ?? []
            if WCSession.isSupported() {
                WCSession.default.delegate = self
                WCSession.default.activate()
            }
        } else {
            loadDemo()
        }
    }

    // MARK: Today's numbers

    private var calendar: Calendar { .current }
    private var todaySnapshot: WatchSnapshot? {
        guard let snapshot, calendar.isDateInToday(snapshot.day) else { return nil }
        return snapshot
    }

    var goal: Int { max(snapshot?.goal ?? 10_000, 1) }
    var friend: String { snapshot?.friend ?? "pip" }
    var streak: Int { snapshot?.streak ?? 0 }
    /// Placeholder until real purchases exist (matches the iPhone's switch).
    var isPremium: Bool { snapshot?.isPremium ?? true }
    var unit: DistanceUnit { DistanceUnit(rawValue: snapshot?.unitRaw ?? "") ?? .miles }

    /// Watch adds from today the iPhone hasn't counted yet.
    private var unconfirmed: [WatchEntry] {
        let applied = Set(todaySnapshot?.appliedWatchIDs ?? [])
        return pending.filter { calendar.isDateInToday($0.date) && !applied.contains($0.id) }
    }

    /// Apple Health steps: whichever device has seen more of them.
    var healthSteps: Int { max(todaySnapshot?.healthSteps ?? 0, watchHealthSteps) }
    var manualSteps: Int {
        (todaySnapshot?.manual.reduce(0) { $0 + $1.steps } ?? 0) + unconfirmed.reduce(0) { $0 + $1.steps }
    }
    var totalSteps: Int { healthSteps + manualSteps }
    var progress: Double { Double(totalSteps) / Double(goal) }
    var percent: Int { Int((progress * 100).rounded()) }
    var goalReached: Bool { totalSteps >= goal }

    /// Stripes inside Pip, bottom first: Apple Health (as walking), then each activity in the order added.
    var stripes: [FillStripe] {
        var list: [FillStripe] = []
        func add(_ kind: ActivityKind, _ steps: Int, _ id: String) {
            let amount = Double(steps) / Double(goal)
            if let last = list.last, last.kind == kind {
                list[list.count - 1].amount += amount
            } else {
                list.append(FillStripe(id: id, kind: kind, amount: amount))
            }
        }
        if healthSteps > 0 { add(.walking, healthSteps, "health") }
        for (index, stripe) in (todaySnapshot?.manual ?? []).enumerated() { add(stripe.kind, stripe.steps, "m\(index)") }
        for entry in unconfirmed { add(entry.kind, entry.steps, entry.id) }
        return list
    }

    /// Room left under the daily limit for hand-added steps.
    var manualStepsLeft: Int { max(StepMath.dailyManualCap - manualSteps, 0) }

    // MARK: Actions

    func add(kind: ActivityKind, amount: Double) {
        let entry = WatchEntry(kind: kind, amount: amount, unit: unit)
        let wasReached = goalReached
        pending.append(entry)
        save(pending, key: Self.pendingKey)
        if demo.isEmpty, WCSession.isSupported(), WCSession.default.activationState == .activated {
            WCSession.default.transferUserInfo(entry.userInfo)
        }
        WKInterfaceDevice.current().play(.click)
        burstID += 1
        let id = burstID
        withAnimation(.easeInOut(duration: 0.25)) { runBurst = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            guard id == self.burstID else { return }
            withAnimation(.easeInOut(duration: 0.25)) { self.runBurst = false }
        }
        afterChange(justReached: !wasReached && goalReached)
    }

    /// Shows the goal cheer once a day (a premium extra), and keeps the watch face badge fresh.
    private func afterChange(justReached: Bool = false) {
        updateBadge()
        guard demo.isEmpty, goalReached, isPremium else { return }
        let today = Self.dayKey(.now)
        guard UserDefaults.standard.string(forKey: Self.cheerDayKey) != today else { return }
        UserDefaults.standard.set(today, forKey: Self.cheerDayKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + (justReached ? 2.6 : 0.4)) {
            WKInterfaceDevice.current().play(.success)
            self.showCheer = true
        }
    }

    private func updateBadge() {
        guard demo.isEmpty else { return }
        let badge = BadgeData(day: calendar.startOfDay(for: .now), steps: totalSteps, manualSteps: manualSteps,
                              goal: goal, friend: friend, isPremium: isPremium)
        guard badge != BadgeData.load() else { return }
        badge.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Apple Health on the watch

    func refreshHealth() async {
        guard demo.isEmpty, HKHealthStore.isHealthDataAvailable(),
              let type = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }
        try? await health.requestAuthorization(toShare: [], read: [type])
        let start = calendar.startOfDay(for: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now)
        let steps: Int = await withCheckedContinuation { done in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
                done.resume(returning: Int(result?.sumQuantity()?.doubleValue(for: .count()) ?? 0))
            }
            health.execute(query)
        }
        await MainActor.run {
            watchHealthSteps = steps
            cleanUp()
            afterChange()
        }
    }

    /// Forgets watch adds the iPhone has saved, and anything older than two days.
    private func cleanUp() {
        let applied = Set(snapshot?.appliedWatchIDs ?? [])
        let cutoff = calendar.date(byAdding: .day, value: -2, to: .now) ?? .now
        let kept = pending.filter { !applied.contains($0.id) && $0.date > cutoff }
        if kept != pending {
            pending = kept
            save(pending, key: Self.pendingKey)
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        // Pick up the latest numbers the iPhone sent while the watch app was closed.
        let context = session.receivedApplicationContext
        if !context.isEmpty { receive(context) }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }

    private func receive(_ context: [String: Any]) {
        guard let data = context["snapshot"] as? Data,
              let new = try? JSONDecoder().decode(WatchSnapshot.self, from: data) else { return }
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.9)) { self.snapshot = new }
            self.save(new, key: Self.snapshotKey)
            self.cleanUp()
            self.afterChange()
        }
    }

    // MARK: Storage

    private static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private static func dayKey(_ date: Date) -> String {
        let d = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(d.year ?? 0)-\(d.month ?? 0)-\(d.day ?? 0)"
    }

    // MARK: Screenshot mode

    private func loadDemo() {
        let premium = demo != "locked"
        snapshot = WatchSnapshot(
            day: calendar.startOfDay(for: .now), goal: 10_000,
            healthSteps: demo == "cheer" ? 7_400 : 4_000,
            manual: demo == "cheer"
                ? [WatchStripe(kindRaw: "running", steps: 2_000), WatchStripe(kindRaw: "dancing", steps: 1_000)]
                : [WatchStripe(kindRaw: "running", steps: 1_500), WatchStripe(kindRaw: "dancing", steps: 740)],
            appliedWatchIDs: [], streak: 5, friend: demo == "terry" ? "terry" : "pip",
            isPremium: premium, unitRaw: "kilometers")
        showCheer = demo == "cheer"
        runBurst = demo == "running"
    }
}

/// One colored stripe inside Pip. `amount` is its share of the daily goal (1.0 = the whole goal).
struct FillStripe: Identifiable, Equatable {
    var id: String
    var kind: ActivityKind
    var amount: Double
}
