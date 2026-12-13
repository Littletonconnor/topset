import Activities
import Foundation
import Observation
import UserNotifications

/// Opens what a tapped notification links to, and shows drafts and reminders as
/// banners while the app is open (iOS hides them in the foreground otherwise).
@Observable
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    /// The link of the last notification tapped, until the tabs open it.
    var link: DeepLink?

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let text = response.notification.request.content.userInfo["link"] as? String
        guard let text, let url = URL(string: text), let link = DeepLink(url: url) else { return }
        await MainActor.run { self.link = link }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // "Rest over" stays quiet while the lifter is looking at the timer.
        notification.request.identifier == "rest-done" ? [] : [.banner, .sound]
    }
}
