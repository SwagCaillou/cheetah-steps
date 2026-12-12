import Foundation
import HealthKit
import Observation

/// Reads steps from Apple Health and keeps today's total and recent history fresh.
@Observable
final class HealthKitManager {
    private let store = HKHealthStore()
    private let stepType = HKQuantityType(.stepCount)
    private var observerQuery: HKObserverQuery?

    /// Steps Apple Health has recorded today (iPhone + Apple Watch, de-duplicated by HealthKit).
    var todaySteps: Int = 0
    /// Start-of-day → steps for the last ~13 months (the calendar reads this).
    var dailySteps: [Date: Int] = [:]
    var isConnected: Bool = UserDefaults.standard.bool(forKey: Keys.healthConnected)

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    init() {
        if isConnected { startObserving() }
    }

    /// Shows the Apple Health permission sheet. Returns true if the request completed.
    @discardableResult
    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }
        let read: Set<HKObjectType> = [stepType, HKQuantityType(.distanceWalkingRunning)]
        do {
            try await store.requestAuthorization(toShare: [], read: read)
            // HealthKit never tells us if read access was denied; we just get zero data.
            await MainActor.run {
                isConnected = true
                UserDefaults.standard.set(true, forKey: Keys.healthConnected)
            }
            startObserving()
            await refresh()
            return true
        } catch {
            return false
        }
    }

    func refresh() async {
        guard isAvailable, isConnected else { return }
        let today = await steps(on: .now)
        let history = await history(days: 400)
        await MainActor.run {
            todaySteps = today
            dailySteps = history
        }
    }

    // MARK: - Queries

    private func steps(on day: Date) async -> Int {
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? .now
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType,
                                          quantitySamplePredicate: predicate,
                                          options: .cumulativeSum) { _, stats, _ in
                let value = stats?.sumQuantity()?.doubleValue(for: .count()) ?? 0
                continuation.resume(returning: Int(value))
            }
            store.execute(query)
        }
    }

    private func history(days: Int) async -> [Date: Int] {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: .now)
        let start = calendar.date(byAdding: .day, value: -(days - 1), to: todayStart) ?? todayStart
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(quantityType: stepType,
                                                    quantitySamplePredicate: predicate,
                                                    options: .cumulativeSum,
                                                    anchorDate: todayStart,
                                                    intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { _, results, _ in
                var map: [Date: Int] = [:]
                results?.enumerateStatistics(from: start, to: .now) { stats, _ in
                    map[stats.startDate] = Int(stats.sumQuantity()?.doubleValue(for: .count()) ?? 0)
                }
                continuation.resume(returning: map)
            }
            store.execute(query)
        }
    }

    /// Re-fetches whenever Health gets new step samples while the app is open.
    private func startObserving() {
        guard isAvailable, observerQuery == nil else { return }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { [weak self] _, completion, _ in
            Task { await self?.refresh() }
            completion()
        }
        observerQuery = query
        store.execute(query)
    }
}
