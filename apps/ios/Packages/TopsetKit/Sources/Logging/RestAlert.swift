import Activities
import DesignSystem
import Foundation
import Store
import UserNotifications

/// "Rest over" when the lifter is out of the app: a Time Sensitive local
/// notification scheduled for the rest's end, with the same chime as in the
/// app and the next set in its body. iOS delivers it itself, so it sounds on
/// time with the phone locked and Topset suspended, which an alert sent from
/// the running app could not promise. In the app the dock says it instead,
/// so the notification is not shown there (`NotificationRouter`), and it is
/// cleared from Notification Center once the lifter is back or logs a set.
/// It follows the workout's rest timer: one at a time, moved when the rest
/// is lengthened or shortened, taken back when it ends.
enum RestAlert {
    nonisolated static let identifier = "rest-over"
    /// Counts follows and cancels, so a schedule that waited on the
    /// permission check never lands after the rest has moved or ended.
    private static var generation = 0

    /// Matches the notification to the rest timer: scheduled for its end, or
    /// cancelled when there is no rest left or the lifter turned Sound when
    /// rest ends off.
    static func follow(_ workout: Workout, athlete: Athlete?, now: Date = .now) {
        cancel()
        guard wanted(by: athlete), let endsAt = workout.restEndsAt, interval(until: endsAt, now: now) != nil
        else { return }
        let progress = WorkoutProgress(workout)
        let next = progress.current.map { WorkoutActivity.nextSet($0, in: progress) }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Rest over")
        content.body = body(next: next)
        content.sound = sound(chime: athlete?.preferences?.sounds ?? true)
        // Through a Focus, like the Clock app's timer.
        content.interruptionLevel = .timeSensitive
        content.relevanceScore = 1
        content.userInfo = ["link": DeepLink.workout.url?.absoluteString ?? ""]
        guard let center else { return }
        let mine = generation
        Task {
            // A lifter who skipped the ask in setup is asked at their first rest,
            // the moment the sound is for.
            if await center.notificationSettings().authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
            }
            // With notifications off, iOS 27 answers a request with an error. The
            // lifter chose that, so nothing is scheduled.
            guard allowed(await center.notificationSettings().authorizationStatus) else { return }
            // Timed from now, after any prompt, so the wait for an answer doesn't
            // push the sound past the rest's end.
            guard mine == generation, let seconds = interval(until: endsAt, now: .now) else { return }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            do {
                try await center.add(request)
            } catch {
                Diagnostics.report(error, area: "rest-alert.schedule")
            }
        }
    }

    /// Whether the lifter wants the end of a rest to sound: Sound when rest ends.
    static func wanted(by athlete: Athlete?) -> Bool {
        athlete?.preferences?.notifyRestDone ?? true
    }

    /// Whether iOS takes a notification from Topset: not once the lifter has turned them off.
    static func allowed(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: true
        case .denied, .notDetermined: false
        @unknown default: false
        }
    }

    /// "Bench Press, set 3 of 4: 185 × 8."
    static func body(next: WorkoutActivityAttributes.NextSet?) -> String {
        next?.alertBody ?? String(localized: "Your next set is ready.")
    }

    /// The two-note chime, or iOS's own sound when the lifter turned sounds off.
    static func sound(chime: Bool) -> UNNotificationSound {
        chime ? UNNotificationSound(named: UNNotificationSoundName(Chime.restOver.fileName)) : .default
    }

    /// Seconds until the rest ends, or nil when it already has (or there is none).
    static func interval(until restEndsAt: Date?, now: Date) -> TimeInterval? {
        guard let restEndsAt else { return nil }
        let seconds = restEndsAt.timeIntervalSince(now)
        return seconds >= 1 ? seconds : nil
    }

    /// Takes back a notification that has not sounded yet, and clears one
    /// that has: once the rest has moved on it says nothing new.
    static func cancel() {
        generation += 1
        center?.removePendingNotificationRequests(withIdentifiers: [identifier])
        clearDelivered()
    }

    /// Clears a "Rest over" already shown, when the lifter is back in the app.
    /// Off the main thread: iOS keeps them in another process, and coming back must not wait for it.
    static func clearDelivered() {
        Task.detached(priority: .utility) { center?.removeDeliveredNotifications(withIdentifiers: [identifier]) }
    }

    /// The notification center, only inside the app: elsewhere, such as the
    /// test runner, `current()` raises an exception and ends the process.
    nonisolated private static var center: UNUserNotificationCenter? {
        Bundle.main.bundleURL.pathExtension == "app" ? .current() : nil
    }
}
