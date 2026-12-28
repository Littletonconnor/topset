import Activities
import Foundation
import Logging
import Observation
import Settings
import Store
import UIKit
import UserNotifications

/// Opens what a tapped notification links to, and shows drafts and reminders as
/// banners while the app is open (iOS hides them in the foreground otherwise).
@Observable
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    /// The link of the last notification tapped, or Start workout's, until the tabs open it.
    var link: DeepLink?
    /// Moves a reminded day to tomorrow; set at launch, when the log is open.
    @ObservationIgnored var moveToTomorrow: (ReminderNote.Move) -> Void = { _ in }
    /// Saves the workout left running, by its id; set at launch.
    @ObservationIgnored var finishWorkout: (String) async -> Void = { _ in }
    /// Asks about the workout left running again hours from now; set at launch.
    @ObservationIgnored var keepGoing: (String) -> Void = { _ in }

    /// UIKit asserts that `completionHandler` runs on the main thread when a tap
    /// opens the app from the background. The `async` form of this method calls
    /// it from wherever the task ends, which crashed TestFlight build 537.1 on
    /// a notification tap, so this form finishes both steps on the main actor.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let content = response.notification.request.content
        let action = WorkoutReminders.Action(rawValue: response.actionIdentifier)
        let running = AppNotifications.RunningAction(rawValue: response.actionIdentifier)
        let workoutID = AppNotifications.workoutID(from: content)
        let (title, body, move) = (content.title, content.body, WorkoutReminders.move(from: content))
        let text = content.userInfo["link"] as? String
        // Finish and Keep going are answered where the lifter is, so they open nothing.
        let link = running == nil ? text.flatMap { URL(string: $0) }.flatMap { DeepLink(url: $0) } : nil
        Diagnostics.note(
            "notification opened", area: "app",
            [
                "linked": .bool(link != nil),
                "action": .name(action.map { "\($0)" } ?? running.map { "\($0)" } ?? "open"),
            ])
        Task { @MainActor in
            if let link { self.link = link }
            switch action {
            case .start: LiveWorkoutActions.shared.startWorkout()
            case .later: WorkoutReminders.remindLater(title: title, body: body)
            case .tomorrow: if let move { self.moveToTomorrow(move) }
            case nil: break
            }
            if let workoutID {
                switch running {
                case .finish: await self.finishWorkout(workoutID)
                case .keepGoing: self.keepGoing(workoutID)
                case nil: break
                }
            }
            completionHandler()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // With the app active, the rest dock and its chime say rest is over.
        // Inactive (Control Center, the app switcher) the dock stays quiet, so
        // the notification sounds.
        // A challenge's result opens by itself or waits on Today, so in the app it needs no banner.
        let id = notification.request.identifier
        guard id == WorkoutActivity.restOverNotificationID || AppNotifications.isChallengeResult(id) else {
            return [.banner, .sound]
        }
        let active = await MainActor.run { UIApplication.shared.applicationState == .active }
        return active ? [] : [.banner, .sound]
    }
}
