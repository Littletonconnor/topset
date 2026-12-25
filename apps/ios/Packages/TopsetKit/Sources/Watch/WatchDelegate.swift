import HealthKit
import UserNotifications
import WatchKit

/// The Watch app's launch, and what watchOS wakes it for.
public final class WatchDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {
    public let model = WristModel()

    public func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        model.start()
    }

    public func applicationDidBecomeActive() { model.sayHello() }

    /// A workout started on the phone: its copy follows, and the session with it.
    public func handle(_ workoutConfiguration: HKWorkoutConfiguration) { model.sayHello() }

    /// The app closed mid-workout: launching has already picked the workout and its session up again.
    public func handleActiveWorkoutRecovery() { model.sayHello() }

    /// The phone's "Rest over" stays quiet while the app is open here: it taps the wrist itself.
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { [] }
}
