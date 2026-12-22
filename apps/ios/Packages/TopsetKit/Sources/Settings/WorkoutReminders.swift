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
            content.body = String(localized: "Tap to start.")
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.at)
            center.add(
                UNNotificationRequest(
                    identifier: "\(prefix)\(index)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    /// Forgets what was set, once iOS has been told to drop every notification.
    public static func forget() { scheduled = nil }

    /// "Push A today", or "Workout today" with no program.
    static func title(_ reminder: WorkoutReminderPlan.Reminder) -> String {
        reminder.day.map { String(localized: "\($0) today") } ?? String(localized: "Workout today")
    }

    /// The reminders to set, none while the setting is off.
    private static func due(in context: ModelContext, now: Date) -> [WorkoutReminderPlan.Reminder] {
        guard let athlete = Profile(context: context).current(), let preferences = athlete.preferences,
            preferences.notifyReminder, let minutes = preferences.reminderMinutes
        else { return [] }
        // Two weeks reach back past the start of any program week.
        let span = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now)
        let recent = ((try? context.fetch(WorkoutQuery.completed(in: span))) ?? []).map { LoggedDay($0) }
        let book = ProgramBook(context: context)
        let ahead = now.addingTimeInterval(Double(WorkoutReminderPlan.daysAhead) * 86_400)
        let running = book.activeProgram().flatMap { program -> WorkoutReminderPlan.Running? in
            guard let days = program.current?.plan.days, let calendar = program.calendar else { return nil }
            return WorkoutReminderPlan.Running(
                days: days, calendar: calendar, changes: book.datedChanges(in: program, from: now, to: ahead),
                log: ProgramLog(programID: program.id, logged: recent))
        }
        return WorkoutReminderPlan(program: running, trainingDays: athlete.trainingDays, minutes: minutes)
            .reminders(now: now, trainedToday: recent.contains { Calendar.current.isDate($0.date, inSameDayAs: now) })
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
