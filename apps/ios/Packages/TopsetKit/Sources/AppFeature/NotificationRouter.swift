import Activities
import Foundation
import Logging
import Observation
import Store
import UIKit
import UserNotifications

/// Opens what a tapped notification links to, and shows drafts and reminders as
/// banners while the app is open (iOS hides them in the foreground otherwise).
@Observable
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    /// The link of the last notification tapped, or Start workout's, until the tabs open it.
    var link: DeepLink?

    /// UIKit asserts that `completionHandler` runs on the main thread when a tap
    /// opens the app from the background. The `async` form of this method calls
    /// it from wherever the task ends, which crashed TestFlight build 537.1 on
    /// a notification tap, so this form finishes both steps on the main actor.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let text = response.notification.request.content.userInfo["link"] as? String
        let link = text.flatMap { URL(string: $0) }.flatMap { DeepLink(url: $0) }
        Diagnostics.note("notification opened", area: "app", ["linked": .bool(link != nil)])
        Task { @MainActor in
            if let link { self.link = link }
            completionHandler()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // With the app active, the rest dock and its chime say rest is over.
        // Inactive (Control Center, the app switcher) the dock stays quiet, so
        // the notification sounds.
        guard notification.request.identifier == WorkoutActivity.restOverNotificationID else {
            return [.banner, .sound]
        }
        let active = await MainActor.run { UIApplication.shared.applicationState == .active }
        return active ? [] : [.banner, .sound]
    }
}
