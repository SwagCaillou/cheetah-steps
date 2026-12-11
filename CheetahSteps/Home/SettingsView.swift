import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(HealthKitManager.self) private var health
    @AppStorage(Keys.dailyGoal) private var goal = GoalCalculator.commonGoal
    @AppStorage(Keys.distanceUnit) private var unitRaw = DistanceUnit.miles.rawValue
    @AppStorage(Keys.remindersOn) private var remindersOn = false
    @AppStorage(Keys.soundsOn) private var soundsOn = true
    @AppStorage(Keys.hasOnboarded) private var hasOnboarded = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily goal") {
                    Stepper(value: $goal, in: 1000...40000, step: 500) {
                        HStack {
                            Image(systemName: "target").foregroundStyle(Theme.sprint)
                            Text("\(goal.formatted()) steps").font(.rounded(16, .bold))
                        }
                    }
                }
                Section("Running distance") {
                    Picker("Units", selection: $unitRaw) {
                        ForEach(DistanceUnit.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                }
                Section("Apple Health") {
                    if health.isConnected {
                        Label("Connected · steps sync automatically", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.runGreen)
                        Text("To change access, open the Health app › Sharing › Apps › Cheetah Steps.")
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Button("Connect Apple Health") { Task { await health.requestAuthorization() } }
                    }
                }
                Section("Reminders") {
                    Toggle("Nudges from Pip", isOn: Binding(
                        get: { remindersOn },
                        set: { on in
                            if on { Task { remindersOn = await ReminderScheduler.requestAndSchedule() } }
                            else { ReminderScheduler.cancel() }
                        }))
                }
                Section("Sounds") {
                    Toggle("Paw boop when adding activity", isOn: $soundsOn)
                }
                Section {
                    Button("Replay onboarding") {
                        dismiss()
                        hasOnboarded = false
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
