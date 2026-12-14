import HealthKit
import SwiftUI
import WidgetKit

/// The iPhone widgets: "Pip at home" and "Quick add" on the Home Screen (Premium),
/// and "Pip's progress" on the Lock Screen (free for everyone).
@main
struct CheetahStepsWidgets: WidgetBundle {
    var body: some Widget {
        PipHomeWidget()
        QuickAddWidget()
        LockScreenWidget()
    }
}

struct PipHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PipHome", provider: TodayProvider()) { entry in
            HomeWidgetView(data: entry.data)
                .widgetURL(entry.data.isPremium ? WidgetLinks.home : WidgetLinks.premium)
                .containerBackground(for: .widget) { HomeWidgetBackground(data: entry.data) }
        }
        .configurationDisplayName("Pip at home")
        .description("Pip in your habitat with today's steps and streak.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct QuickAddWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuickAdd", provider: TodayProvider()) { entry in
            QuickAddWidgetView(data: entry.data)
                .widgetURL(entry.data.isPremium ? WidgetLinks.home : WidgetLinks.premium)
                .containerBackground(WidgetStyle.cream, for: .widget)
        }
        .configurationDisplayName("Quick add")
        .description("Add a short walk, run or dance without opening the app.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PipLock", provider: TodayProvider()) { entry in
            LockScreenWidgetView(data: entry.data)
                .widgetURL(WidgetLinks.home)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Pip's progress")
        .description("Today's steps and how close you are to your goal.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

/// E, F and G: the same badges as on the Apple Watch face.
struct LockScreenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var data: TodayWidgetData

    var body: some View {
        switch family {
        case .accessoryRectangular:
            BadgeWideView(steps: data.steps, goal: data.goal, friend: data.friend)
        case .accessoryInline:
            Text("\(data.percent)% · \(data.steps.formatted()) steps")
        default:
            BadgeRingView(progress: data.progress, friend: data.friend)
        }
    }
}

// MARK: - Timeline

struct TodayEntry: TimelineEntry {
    let date: Date
    let data: TodayWidgetData
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: .now, data: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        if context.isPreview { completion(TodayEntry(date: .now, data: .sample)); return }
        Task { completion(TodayEntry(date: .now, data: await current())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        Task {
            let entry = TodayEntry(date: .now, data: await current())
            // The app refreshes the widgets whenever something changes; this also picks up new steps.
            let calendar = Calendar.current
            let soon = calendar.date(byAdding: .minute, value: 15, to: .now) ?? .now
            let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? soon
            completion(Timeline(entries: [entry], policy: .after(min(soon, midnight))))
        }
    }

    /// The app's last numbers, topped up with any newer Apple Health steps.
    private func current() async -> TodayWidgetData {
        var data = TodayWidgetData.load() ?? .empty
        if !data.isToday { data = data.freshDay() }
        data.healthSteps = max(data.healthSteps, await healthStepsToday())
        return data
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
