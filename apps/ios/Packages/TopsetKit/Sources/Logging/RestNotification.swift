import Foundation
import Store
import UserNotifications

/// "Rest done" for a lifter who left the app mid-rest. iOS shows a local
/// notification only while the app is in the background, which is exactly
/// when it is wanted. One at a time: a new rest replaces the last.
enum RestNotification {
    static let identifier = "rest-done"

    /// Schedules the notification for the end of this rest, if the lifter wants it.
    static func schedule(after seconds: Int, exercise: String?, athlete: Athlete?) {
        cancel()
        guard seconds > 0, athlete?.preferences?.notifyRestDone ?? true else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Rest done")
        content.body =
            exercise.map { String(localized: "\($0) · your next set is ready") }
            ?? String(localized: "Your next set is ready")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    /// Takes back a rest notification that has not fired yet.
    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
