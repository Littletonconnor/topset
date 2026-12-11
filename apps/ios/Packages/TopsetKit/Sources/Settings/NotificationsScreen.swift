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
    let permissions: SystemPermissions

    @Bindable private var preferences: Preferences
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var allowed = true

    init(athlete: Athlete, permissions: SystemPermissions) {
        self.athlete = athlete
        self.permissions = permissions
        preferences = athlete.preferences ?? Preferences()
    }

    var body: some View {
        Form {
            if !allowed {
                Section {
                    Button("Turn on notifications", action: turnOn)
                } footer: {
                    Text("Notifications are off for Topset in iOS, so none of these can arrive.")
                }
            }
            Section {
                Toggle(isOn: $preferences.notifyRestDone) {
                    labelled("Rest done", detail: "Only when the app is in the background")
                }
                Toggle(isOn: $preferences.notifyReminder) {
                    labelled("Workout reminder", detail: "At your reminder time on training days")
                }
                if preferences.notifyReminder {
                    DatePicker("Reminder time", selection: reminderTime, displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Send me")
            } footer: {
                Text(reminderFooter)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) { allowed = await permissions.notificationsAllowed() }
        .onChange(of: preferences.notifyRestDone) { save() }
        .onChange(of: preferences.notifyReminder) { _, on in
            if on, preferences.reminderMinutes == nil { preferences.reminderMinutes = WorkoutReminders.defaultMinutes }
            if on, !allowed { turnOn() }
            save()
        }
    }

    private var reminderFooter: LocalizedStringKey {
        athlete.trainingDays.isEmpty
            ? "Reminders follow your training days. Pick them in You › Profile."
            : "Rest done arrives only while you are away from the app. Nothing Topset sends is promotional."
    }

    private func labelled(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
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
