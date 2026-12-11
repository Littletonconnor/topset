import Contracts
import Foundation
import Store
import UserNotifications

/// Workout reminders: one repeating local notification per training day, at
/// the lifter's reminder time. Rescheduled whenever the days or time change.
enum WorkoutReminders {
    static let defaultMinutes = 18 * 60
    private static let prefix = "workout-reminder-"

    /// Replaces the scheduled reminders with ones that match the athlete now.
    static func update(for athlete: Athlete) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Weekday.allCases.map { prefix + $0.rawValue })
        guard let preferences = athlete.preferences, preferences.notifyReminder,
            let minutes = preferences.reminderMinutes
        else { return }
        for day in athlete.trainingDays {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Training day")
            content.body = String(localized: "Your workout is ready when you are.")
            let trigger = UNCalendarNotificationTrigger(dateMatching: components(day, minutes: minutes), repeats: true)
            center.add(UNNotificationRequest(identifier: prefix + day.rawValue, content: content, trigger: trigger))
        }
    }

    /// The weekday, hour and minute a reminder repeats on. Calendar counts
    /// Sunday as 1; the schema's week starts on Monday.
    static func components(_ day: Weekday, minutes: Int) -> DateComponents {
        var components = DateComponents()
        components.weekday = day.number % 7 + 1
        components.hour = minutes / 60
        components.minute = minutes % 60
        return components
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
