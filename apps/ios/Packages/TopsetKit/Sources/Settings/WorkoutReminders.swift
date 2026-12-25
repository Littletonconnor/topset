import Contracts
import Foundation
import Store
import SwiftData
import UserNotifications

/// Workout reminders: a local notification on each day a workout is due in the
/// next four weeks, naming it and its first set, half an hour before the lifter
/// usually starts or at the time they picked. Set again when the setting
/// changes and each time the app leaves the screen, so a day moved, rested or
/// already done never reminds.
public enum WorkoutReminders {
    static let defaultMinutes = ReminderNotes.defaultMinutes
    static let prefix = "workout-reminder-"
    /// The reminders last set, so leaving the app with nothing changed costs nothing.
    private static var scheduled: [ReminderNote]?

    /// Replaces the scheduled reminders with the ones due from now.
    public static func update(in context: ModelContext, now: Date = .now) {
        if ReminderNotes.hasTrained(on: now, in: context) { dropLater() }
        let due = ReminderNotes.due(in: context, now: now)
        guard due != scheduled, let center else { return }
        scheduled = due
        center.setNotificationCategories(categories)
        // Earlier builds set one repeating reminder per weekday.
        let earlier = Weekday.allCases.map { prefix + $0.rawValue }
        center.removePendingNotificationRequests(
            withIdentifiers: earlier + (0...WorkoutReminderPlan.daysAhead).map { "\(prefix)\($0)" })
        for (index, note) in due.enumerated() {
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: note.at)
            center.add(
                UNNotificationRequest(
                    identifier: "\(prefix)\(index)", content: content(note),
                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    /// Outside the app, such as in the test runner, `current()` ends the process.
    static var center: UNUserNotificationCenter? {
        Bundle.main.bundleURL.pathExtension == "app" ? .current() : nil
    }

    /// Forgets what was set, once iOS has been told to drop every notification.
    public static func forget() { scheduled = nil }

    /// Turns them on from Today's question, half an hour before the usual
    /// start. False, and they stay off, when iOS says no.
    public static func turnOn(in context: ModelContext, permissions: SystemPermissions) async -> Bool {
        guard let preferences = Profile(context: context).current()?.preferences else { return false }
        var allowed = await permissions.notificationsAllowed()
        if !allowed, !preferences.askedForNotifications {
            preferences.askedForNotifications = true
            allowed = await permissions.requestNotifications()
        }
        if allowed { preferences.notifyReminder = true }
        Profile(context: context).save()
        Diagnostics.note("reminders answered", area: "settings", ["on": .bool(allowed)])
        if allowed { update(in: context) }
        return allowed
    }

    /// Today at that time of day, for the time picker.
    static func date(minutes: Int, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    /// Minutes after midnight of a time from the picker.
    static func minutes(of date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}
