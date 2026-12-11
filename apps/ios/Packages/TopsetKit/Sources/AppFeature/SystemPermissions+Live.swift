import Store
import UserNotifications

extension SystemPermissions {
    /// The real prompts. Health access is a no-op until the Health target
    /// lands; it then passes its own request here.
    static let live = SystemPermissions(
        requestHealth: {},
        requestNotifications: {
            (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]))
                ?? false
        },
        notificationsAllowed: {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
        }
    )
}
