import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// You › Notifications: the few kinds Topset sends, each its own switch, and
/// the time for workout reminders. When iOS has notifications off, a row says
/// so and leads to the fix.
struct NotificationsScreen: View {
    let athlete: Athlete
    @Bindable var preferences: Preferences
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var allowed = true

    var body: some View {
        Form {
            if !allowed {
                Section {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Label {
                            Text("Notifications are off").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        } icon: {
                            Image(glyph: "bell").foregroundStyle(Palette.caution)
                        }
                        Text("Notifications are off for Topset in iOS, so none of these can arrive.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        Button("Turn on notifications", action: turnOn).buttonStyle(.pillProminent)
                    }
                    .padding(.vertical, Space.s1)
                }
            }
            Section {
                Toggle(isOn: $preferences.notifyRestDone) {
                    labelled("Rest over", detail: "When a rest ends and you're out of the app")
                }
                Toggle(isOn: $preferences.notifyAIDrafts) {
                    labelled("Drafts to review", detail: "When your AI proposes something")
                }
                Toggle(isOn: $preferences.notifyReminder) {
                    labelled("Workout reminders", detail: "On training days")
                }
                DatePicker("Reminder time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .disabled(!preferences.notifyReminder)
                Toggle(isOn: $preferences.notifyWeeklySummary) {
                    labelled("Weekly summary", detail: "Sunday evening, with your AI's headline")
                }
            } header: {
                SectionLabel("Send me")
            } footer: {
                Text(reminderFooter)
            }
            // With iOS's switch off none of these can arrive, so they dim.
            .disabled(!allowed)
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) { allowed = await permissions.notificationsAllowed() }
        .onChange(of: preferences.notifyRestDone) { save() }
        .onChange(of: preferences.notifyAIDrafts) { save() }
        .onChange(of: preferences.notifyWeeklySummary) { _, on in
            if on, !allowed { turnOn() }
            save()
            WeeklySummary.schedule(in: context)
        }
        .onChange(of: preferences.notifyReminder) { _, on in
            if on, preferences.reminderMinutes == nil { preferences.reminderMinutes = WorkoutReminders.defaultMinutes }
            if on, !allowed { turnOn() }
            save()
        }
    }

    private var reminderFooter: LocalizedStringKey {
        athlete.trainingDays.isEmpty
            ? "Reminders follow your training days. Pick them in You › Profile."
            : "Nothing promotional, ever."
    }

    private func labelled(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).foregroundStyle(Palette.ink)
            Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: { WorkoutReminders.date(minutes: preferences.reminderMinutes ?? WorkoutReminders.defaultMinutes) },
            set: {
                preferences.reminderMinutes = WorkoutReminders.minutes(of: $0)
                save()
            }
        )
    }

    /// Asks iOS the first time; after a refusal only the Settings app can turn them on.
    private func turnOn() {
        Task {
            if preferences.askedForNotifications {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            } else {
                preferences.askedForNotifications = true
                allowed = await permissions.requestNotifications()
                save()
            }
        }
    }

    private func save() {
        Profile(context: context).save()
        WorkoutReminders.update(for: athlete)
    }
}
