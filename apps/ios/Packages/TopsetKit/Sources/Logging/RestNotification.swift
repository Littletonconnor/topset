import Foundation
import Store
import UserNotifications

/// "Rest done" for a lifter who left the app mid-rest. iOS shows a local
/// notification only while the app is in the background, which is exactly
/// when it is wanted. It follows the workout's rest timer: one at a time,
/// moved when the rest is lengthened or shortened, taken back when it ends.
enum RestNotification {
    static let identifier = "rest-done"

    /// Matches the notification to the rest timer: scheduled for when it ends,
    /// or cancelled when there is no rest left or the lifter turned it off.
    static func follow(restEndsAt: Date?, exercise: String?, athlete: Athlete?, now: Date = .now) {
        cancel()
        guard athlete?.preferences?.notifyRestDone ?? true, let seconds = interval(until: restEndsAt, now: now)
        else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Rest done")
        content.body =
            exercise.map { String(localized: "\($0) · your next set is ready") }
            ?? String(localized: "Your next set is ready")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    /// Seconds until the rest ends, or nil when it already has (or there is none).
    static func interval(until restEndsAt: Date?, now: Date) -> TimeInterval? {
        guard let restEndsAt else { return nil }
        let seconds = restEndsAt.timeIntervalSince(now)
        return seconds >= 1 ? seconds : nil
    }

    /// Takes back a rest notification that has not fired yet.
    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
