import Foundation
import Store
import SwiftData
import UserNotifications

/// What touching and holding a reminder offers: start, an hour's wait, or tomorrow.
/// The list iOS keeps also holds the running workout's own buttons.
extension WorkoutReminders {
    public nonisolated enum Action: String, Sendable {
        case start = "reminder-start"
        case later = "reminder-later"
        case tomorrow = "reminder-tomorrow"
    }

    private static let laterID = prefix + "later"
    /// The category of a day that can still move this week, and of one that can't.
    static let movable = "workout-reminder"
    static let fixed = "workout-reminder-fixed"

    static var categories: Set<UNNotificationCategory> {
        let start = UNNotificationAction(
            identifier: Action.start.rawValue, title: String(localized: "Start"), options: .foreground,
            icon: UNNotificationActionIcon(systemImageName: "play"))
        let later = UNNotificationAction(
            identifier: Action.later.rawValue, title: String(localized: "Remind me in an hour"),
            icon: UNNotificationActionIcon(systemImageName: "clock"))
        let tomorrow = UNNotificationAction(
            identifier: Action.tomorrow.rawValue, title: String(localized: "Move to tomorrow"),
            icon: UNNotificationActionIcon(systemImageName: "calendar"))
        return [
            UNNotificationCategory(
                identifier: movable, actions: [start, later, tomorrow], intentIdentifiers: []),
            UNNotificationCategory(identifier: fixed, actions: [start, later], intentIdentifiers: []),
            AppNotifications.runningCategory,
        ]
    }

    static func content(_ note: ReminderNote) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = note.title
        content.body = note.body
        content.sound = .default
        content.categoryIdentifier = note.move == nil ? fixed : movable
        if let move = note.move { content.userInfo = ["day": move.dayKey, "to": move.to] }
        return content
    }

    /// The day a delivered reminder can move, read back from it.
    public nonisolated static func move(from content: UNNotificationContent) -> ReminderNote.Move? {
        guard let day = content.userInfo["day"] as? String, let to = content.userInfo["to"] as? String else {
            return nil
        }
        return ReminderNote.Move(dayKey: day, to: to)
    }

    /// The same reminder again in an hour.
    public static func remindLater(title: String, body: String) {
        let content = content(ReminderNote(at: .now, title: title, body: body, move: nil))
        center?.add(
            UNNotificationRequest(
                identifier: laterID, content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3_600, repeats: false)))
    }

    /// Takes the hour's reminder back once the workout has started.
    public static func dropLater() {
        center?.removePendingNotificationRequests(withIdentifiers: [laterID])
    }

    /// Moves the day to tomorrow and sets the reminders again.
    public static func moveToTomorrow(_ move: ReminderNote.Move, in context: ModelContext) {
        ProgramBook(context: context).move(move)
        update(in: context)
    }
}
