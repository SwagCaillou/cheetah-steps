import AppIntents
import Foundation
import WidgetKit

/// A quick add button on the Home Screen widget: adds a ready-made amount of an activity
/// without opening the app. The app saves it with the rest of the logs next time it opens.
struct QuickAddIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick add activity"
    static var description = IntentDescription("Adds a short activity to today's steps.")
    /// Only for the widget buttons, not a Shortcuts action.
    static var isDiscoverable: Bool = false

    @Parameter(title: "Activity")
    var choice: String

    init() {}

    init(_ choice: QuickAddChoice) {
        self.choice = choice.rawValue
    }

    func perform() async throws -> some IntentResult {
        guard let pick = QuickAddChoice(rawValue: choice) else { return .result() }
        var data = TodayWidgetData.load() ?? .empty
        if !data.isToday { data = data.freshDay() }
        // Free members can only log walking.
        guard data.isPremium || pick.kind == .walking else { return .result() }

        let entry = WatchEntry(kind: pick.kind, amount: pick.amount(unit: data.unit), unit: data.unit)
        // Same daily limit on hand-added steps as the app.
        guard data.manualSteps + entry.steps <= StepMath.dailyManualCap else { return .result() }

        WidgetInbox.save(WidgetInbox.load() + [entry])
        if let last = data.manual.last, last.kindRaw == entry.kindRaw {
            data.manual[data.manual.count - 1].steps += entry.steps
        } else {
            data.manual.append(WatchStripe(kindRaw: entry.kindRaw, steps: entry.steps))
        }
        data.save()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
