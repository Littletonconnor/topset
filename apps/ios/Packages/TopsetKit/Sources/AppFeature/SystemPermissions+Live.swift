import Health
import Store
import UserNotifications

extension SystemPermissions {
    /// The real prompts. Health access shows Health's own sheet and returns
    /// on the lifter's answer; the recent days are read behind the next screen,
    /// so a long history never holds up the button that asked.
    static func live(health: HealthService) -> SystemPermissions {
        SystemPermissions(
            requestHealth: {
                if await health.askForAccess() { health.startReading() }
            },
            requestNotifications: {
                (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]))
                    ?? false
            },
            notificationsAllowed: {
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            },
            saveBodyToHealth: { await health.exportBody() },
            healthNeedsAsking: { await health.needsAsking() },
            healthRead: { await health.finishReading() }
        )
    }
}
