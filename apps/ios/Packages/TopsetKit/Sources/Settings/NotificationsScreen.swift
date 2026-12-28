import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

/// You › Notifications: the few kinds Topset sends, each its own switch, and
/// the time for workout reminders. When iOS has notifications off, a row says
/// so and leads to the fix.
struct NotificationsScreen: View {
    @Bindable var preferences: Preferences
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var allowed = true
    @State private var usual: UsualStart?

    var body: some View {
        Form {
            scene
            if !allowed {
                Section {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Label {
                            Text("Notifications are off").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        } icon: {
                            Image(systemName: "bell").foregroundStyle(Palette.attention)
                        }
                        Text("Turn them on in iOS to get these.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        Button("Turn on notifications", action: turnOn).buttonStyle(.pillProminent)
                    }
                    .padding(.vertical, Space.s1)
                }
            }
            Section {
                reminderRows
                Toggle(isOn: $preferences.notifyWeeklySummary) {
                    labelled("Your week", detail: "6 PM on its last day, unless you’ve looked")
                }
                Toggle(isOn: $preferences.notifyChallengeResults) {
                    labelled("Challenge results", detail: "Once, when a challenge ends")
                }
                Toggle(isOn: $preferences.notifyAIDrafts) {
                    labelled("Drafts to review", detail: "When your AI proposes something")
                }
            } header: {
                SectionLabel("Send me")
            } footer: {
                Text("Reminders follow your program, or the training days in You › Profile.")
            }
            // With iOS's switch off none of these can arrive, so they dim.
            .disabled(!allowed)
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { usual = UsualStart.read(in: context) }
        .task(id: scenePhase) { allowed = await permissions.notificationsAllowed() }
        .onChange(of: preferences.notifyAIDrafts) { save() }
        .onChange(of: preferences.notifyChallengeResults) { save() }
        .onChange(of: preferences.notifyWeeklySummary) { _, on in
            if on, !allowed { turnOn() }
            save()
            Task { await WeeklySummary.schedule(in: context) }
        }
        .onChange(of: preferences.notifyReminder) { _, on in
            // With no usual start yet, the picker's own time.
            if on, usual == nil, preferences.reminderMinutes == nil {
                preferences.reminderMinutes = WorkoutReminders.defaultMinutes
            }
            if on, !allowed { turnOn() }
            save()
        }
    }

    /// The switch, whether the reminder follows the lifter, and the time when it doesn't.
    @ViewBuilder private var reminderRows: some View {
        Toggle(isOn: $preferences.notifyReminder) {
            labelled("Workout reminders", detail: "On the days a workout is due")
        }
        if usual != nil {
            Picker("When", selection: followsUsual) {
                Text("Before my usual start").tag(true)
                Text("At a set time").tag(false)
            }
            .disabled(!preferences.notifyReminder)
        }
        if usual == nil || preferences.reminderMinutes != nil {
            DatePicker("Reminder time", selection: reminderTime, displayedComponents: .hourAndMinute)
                .disabled(!preferences.notifyReminder)
        }
    }

    @ViewBuilder private var scene: some View {
        if let usual, allowed, preferences.notifyReminder, preferences.reminderMinutes == nil {
            Section {
                starts(usual).listRowInsets(EdgeInsets()).listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
        } else {
            timeScene
        }
    }

    /// In the light of the hour the reminder comes, so it changes with the time picked.
    private var timeScene: some View {
        let on = allowed && preferences.notifyReminder
        return SceneSection(
            SceneCard(
                "kettlebell-swing",
                title: on
                    ? Text("Workout days at \(reminderTime.wrappedValue, format: .dateTime.hour().minute())")
                    : Text("Train when it suits you"),
                detail: on ? nil : Text("Turn on reminders to hear on workout days."),
                light: on ? TrailLight(at: reminderTime.wrappedValue) : TrailLight(at: .now)))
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

    /// Follows the lifter with no time of its own; a set time starts from where the reminder is now.
    private var followsUsual: Binding<Bool> {
        Binding(
            get: { preferences.reminderMinutes == nil },
            set: { follows in
                let now = usual.map { UsualStart.reminder(for: $0.weekday) } ?? WorkoutReminders.defaultMinutes
                preferences.reminderMinutes = follows ? nil : now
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
        WorkoutReminders.update(in: context)
    }
}

extension NotificationsScreen {
    /// Why the reminder comes when it does: a dot for each of the last workouts, and the line half an hour before.
    private func starts(_ usual: UsualStart) -> some View {
        let reminder = UsualStart.reminder(for: usual.weekday)
        return StartSky(
            title: ReminderText.usual(usual), detail: ReminderText.weekends(usual),
            dots: usual.shown.map { start in
                let day = LocalDate.date(from: start.day)?.formatted(.dateTime.month(.abbreviated).day())
                return .init(minutes: start.minutes, day: day ?? "")
            },
            line: .init(minutes: reminder, text: ReminderText.time(reminder)),
            light: TrailLight(at: WorkoutReminders.date(minutes: reminder)))
    }
}
