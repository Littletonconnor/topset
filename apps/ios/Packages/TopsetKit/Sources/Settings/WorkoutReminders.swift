import Contracts
import Foundation
import Store
import SwiftData
import UserNotifications

/// Workout reminders: a local notification on each day a workout is due in the
/// next four weeks, at the lifter's reminder time, naming the workout. Set
/// again when the setting changes and each time the app leaves the screen, so
/// a day moved, rested or already done never reminds.
public enum WorkoutReminders {
    static let defaultMinutes = 18 * 60
    private static let prefix = "workout-reminder-"
    /// The reminders last set, so leaving the app with nothing changed costs nothing.
    private static var scheduled: [WorkoutReminderPlan.Reminder]?

    /// Replaces the scheduled reminders with the ones due from now.
    public static func update(in context: ModelContext, now: Date = .now) {
        let due = due(in: context, now: now)
        // Outside the app, such as in the test runner, `current()` ends the process.
        guard due != scheduled, Bundle.main.bundleURL.pathExtension == "app" else { return }
        scheduled = due
        let center = UNUserNotificationCenter.current()
        // Earlier builds set one repeating reminder per weekday.
        let earlier = Weekday.allCases.map { prefix + $0.rawValue }
        center.removePendingNotificationRequests(
            withIdentifiers: earlier + (0..<WorkoutReminderPlan.daysAhead).map { "\(prefix)\($0)" })
        for (index, reminder) in due.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = title(reminder)
            content.body = body(reminder)
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.at)
            center.add(
                UNNotificationRequest(
                    identifier: "\(prefix)\(index)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    /// Forgets what was set, once iOS has been told to drop every notification.
    public static func forget() { scheduled = nil }

    /// "Push A today", or "Workout today" with no program. After two weeks away, "An easier Push A".
    static func title(_ reminder: WorkoutReminderPlan.Reminder) -> String {
        if reminder.easyMinutes != nil {
            return reminder.day.map { String(localized: "An easier \($0)") } ?? String(localized: "An easier workout")
        }
        return reminder.day.map { String(localized: "\($0) today") } ?? String(localized: "Workout today")
    }

    static func body(_ reminder: WorkoutReminderPlan.Reminder) -> String {
        guard let minutes = reminder.easyMinutes else { return String(localized: "Tap to start.") }
        return String(localized: "Two sets a lift, about \(minutes) min")
    }

    /// The reminders to set, none while the setting is off.
    static func due(in context: ModelContext, now: Date) -> [WorkoutReminderPlan.Reminder] {
        guard let athlete = Profile(context: context).current(), let preferences = athlete.preferences,
            preferences.notifyReminder, let minutes = preferences.reminderMinutes
        else { return [] }
        let today = DateInterval(start: Calendar.current.startOfDay(for: now), end: now)
        let trainedToday = (Diagnostics.attempt { try context.fetchCount(WorkoutQuery.completed(in: today)) } ?? 0) > 0
        let book = ProgramBook(context: context)
        let running = book.activeProgram().flatMap { book.running($0, now: now) }
        let waiting = book.waitingProgram().flatMap { book.running($0, now: now) }
        return WorkoutReminderPlan(
            program: running, waiting: waiting, trainingDays: athlete.trainingDays, minutes: minutes,
            comeback: book.comeback(for: athlete)
        ).reminders(now: now, trainedToday: trainedToday)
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
