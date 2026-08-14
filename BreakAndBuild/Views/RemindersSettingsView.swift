import SwiftUI
import SwiftData

struct RemindersSettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @AppStorage(ReminderScheduler.milestonesKey) private var milestonesOn = false
    @AppStorage(ReminderScheduler.nudgesKey) private var nudgesOn = false
    @AppStorage(ReminderScheduler.dailyWinKey) private var dailyWinOn = false
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Daily win reminder", isOn: $dailyWinOn)
                    Toggle("Milestone celebrations", isOn: $milestonesOn)
                    Toggle("Pattern-based nudges", isOn: $nudgesOn)
                } footer: {
                    Text("Everything is scheduled on your device — nothing leaves it. The daily win reminder is a warm 8 pm nudge to bank today's win. Celebrations land when a counter reaches a milestone. Nudges arrive just before a window where you've slipped before, to back you up — never to shame you. Quiet hours: nothing before 9 am or after 9 pm.")
                }

                if permissionDenied {
                    Section {
                        Label("Notifications are turned off for Break & Build. Enable them in the Settings app to receive reminders.",
                              systemImage: "bell.slash")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Reminders")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: milestonesOn) { _, _ in Task { await applyChange() } }
            .onChange(of: nudgesOn) { _, _ in Task { await applyChange() } }
            .onChange(of: dailyWinOn) { _, _ in Task { await applyChange() } }
        }
    }

    @MainActor
    private func applyChange() async {
        if milestonesOn || nudgesOn || dailyWinOn {
            let granted = await ReminderScheduler.requestAuthorization()
            permissionDenied = !granted
            if !granted {
                milestonesOn = false
                nudgesOn = false
                dailyWinOn = false
            }
        }
        ReminderScheduler.reschedule(context: context)
    }
}
