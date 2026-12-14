import Health
import Store
import UserNotifications

extension SystemPermissions {
    /// The real prompts. Health access shows Health's own sheet, then reads
    /// the recent days at once.
    static func live(health: HealthService) -> SystemPermissions {
        SystemPermissions(
            requestHealth: { await health.requestAccess() },
            requestNotifications: {
                (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]))
                    ?? false
            },
            notificationsAllowed: {
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            },
            saveBodyToHealth: { await health.exportBody() },
            healthNeedsAsking: { await health.needsAsking() }
        )
    }
}
