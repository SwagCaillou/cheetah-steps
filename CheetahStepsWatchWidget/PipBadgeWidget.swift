import HealthKit
import SwiftUI
import WidgetKit

/// The watch face badges ("complications"): Pip's face in a progress ring, plus wide and one-line versions.
@main
struct CheetahStepsWidgets: WidgetBundle {
    var body: some Widget {
        PipBadgeWidget()
    }
}

struct PipBadgeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PipBadge", provider: BadgeProvider()) { entry in
            BadgeEntryView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Pip's progress")
        .description("Today's steps and how close you are to your goal.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}

struct BadgeEntry: TimelineEntry {
    let date: Date
    let steps: Int
    let goal: Int
    let friend: String
    let locked: Bool

    var progress: Double { Double(steps) / Double(max(goal, 1)) }
    var percent: Int { Int((progress * 100).rounded()) }

    static let sample = BadgeEntry(date: .now, steps: 6_240, goal: 10_000, friend: "pip", locked: false)
}

struct BadgeProvider: TimelineProvider {
    func placeholder(in context: Context) -> BadgeEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (BadgeEntry) -> Void) {
        if context.isPreview { completion(.sample); return }
        Task { completion(await current()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BadgeEntry>) -> Void) {
        Task {
            let entry = await current()
            // The watch app refreshes the badge whenever something changes; this also catches new steps.
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    /// The watch app's last numbers, topped up with any newer Apple Health steps.
    private func current() async -> BadgeEntry {
        let saved = BadgeData.load()
        let isToday = saved.map { Calendar.current.isDateInToday($0.day) } ?? false
        let savedSteps = isToday ? (saved?.steps ?? 0) : 0
        let manual = isToday ? (saved?.manualSteps ?? 0) : 0
        let fresh = await healthStepsToday() + manual
        return BadgeEntry(date: .now, steps: max(savedSteps, fresh), goal: saved?.goal ?? 10_000,
                          friend: saved?.friend ?? "pip", locked: !(saved?.isPremium ?? true))
    }

    private func healthStepsToday() async -> Int {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return 0 }
        let store = HKHealthStore()
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now)
        return await withCheckedContinuation { done in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
                done.resume(returning: Int(result?.sumQuantity()?.doubleValue(for: .count()) ?? 0))
            }
            store.execute(query)
        }
    }
}

struct BadgeEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BadgeEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            BadgeWideView(steps: entry.steps, goal: entry.goal, friend: entry.friend, locked: entry.locked)
        case .accessoryInline:
            if entry.locked {
                Label("Cheetah Steps", systemImage: "lock.fill")
            } else {
                Text("\(entry.percent)% · \(entry.steps.formatted()) steps")
            }
        case .accessoryCorner:
            Image(entry.friend == "terry" ? "TerryTop" : "PipFace")
                .resizable()
                .scaledToFit()
                .widgetLabel {
                    if entry.locked {
                        Text("Premium")
                    } else {
                        Gauge(value: min(entry.progress, 1)) { Text("Steps") }
                            .tint(Color(hex: 0xFF8C29))
                    }
                }
        default:
            BadgeRingView(progress: entry.progress, friend: entry.friend, locked: entry.locked)
        }
    }
}
