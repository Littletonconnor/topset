import Activities
import DesignSystem
import Foundation
import Store
import UserNotifications

/// "Rest over": the buzz when a rest ends while the lifter is out of the app,
/// naming the set that comes next. The Live Activity flips to Rest over at
/// the same moment; this is what makes the phone buzz, so it is Time
/// Sensitive and gets through a Focus. iOS shows a local notification only
/// while the app is in the background, which is exactly when it is wanted.
/// It follows the workout's rest timer: one at a time, moved when the rest
/// is lengthened or shortened, taken back when it ends.
enum RestNotification {
    static let identifier = "rest-done"

    /// Matches the notification to the rest timer: scheduled for when it ends,
    /// or cancelled when there is no rest left or the lifter turned it off.
    static func follow(
        restEndsAt: Date?, next: WorkoutActivityAttributes.NextSet?, athlete: Athlete?, now: Date = .now
    ) {
        cancel()
        guard athlete?.preferences?.notifyRestDone ?? true, let seconds = interval(until: restEndsAt, now: now)
        else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Rest over")
        content.body = body(next: next)
        // The same two-note chime as in the app, unless the lifter turned sounds off.
        content.sound =
            athlete?.preferences?.sounds ?? true
            ? UNNotificationSound(named: UNNotificationSoundName(Chime.restOver.fileName)) : .default
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["link": DeepLink.workout.url?.absoluteString ?? ""]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    /// "Bench Press, set 3 of 4: 185 × 8."
    static func body(next: WorkoutActivityAttributes.NextSet?) -> String {
        guard let next else { return String(localized: "Your next set is ready.") }
        return String(localized: "\(next.exercise), \(next.place): \(next.figure).")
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
