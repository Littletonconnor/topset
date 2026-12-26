import Foundation
import UserNotifications

/// What touching and holding "Upper B is still running" offers: Finish, which
/// saves the workout, and Keep going, which asks again hours later. Neither
/// opens the app.
extension AppNotifications {
    public nonisolated enum RunningAction: String, Sendable {
        case finish = "still-running-finish"
        case keepGoing = "still-running-keep-going"
    }

    static let stillRunningCategory = "workout-still-running"
    static let workoutKey = "workout"

    /// Registered with the reminders' own categories: iOS keeps one list, and setting it replaces the last.
    public static var runningCategory: UNNotificationCategory {
        let finish = UNNotificationAction(
            identifier: RunningAction.finish.rawValue, title: String(localized: "Finish"),
            icon: UNNotificationActionIcon(systemImageName: "checkmark"))
        let keepGoing = UNNotificationAction(
            identifier: RunningAction.keepGoing.rawValue, title: String(localized: "Keep going"),
            icon: UNNotificationActionIcon(systemImageName: "play"))
        return UNNotificationCategory(
            identifier: stillRunningCategory, actions: [finish, keepGoing], intentIdentifiers: [])
    }

    /// The workout a delivered "still running" is about, read back from it.
    public nonisolated static func workoutID(from content: UNNotificationContent) -> String? {
        content.userInfo[workoutKey] as? String
    }
}
