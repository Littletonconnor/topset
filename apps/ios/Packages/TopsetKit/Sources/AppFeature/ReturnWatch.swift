import Foundation
import Store
import UIKit

/// Times coming back to Topset, from iOS bringing it on screen to its first
/// drawn turn. Most freezes in the logs are there, and Sentry's hang report
/// can't see them: it looks away until the app is active, which is after most
/// of the wait. So each step names itself here.
@MainActor
final class ReturnWatch: NSObject {
    static let current = ReturnWatch()

    private var cameAt: ContinuousClock.Instant?
    /// When iOS said the app is active.
    private var activeAt: ContinuousClock.Instant?

    init(center: NotificationCenter = .default) {
        super.init()
        center.addObserver(
            self, selector: #selector(cameOnScreen), name: UIApplication.willEnterForegroundNotification, object: nil)
        center.addObserver(
            self, selector: #selector(becameActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc func cameOnScreen() { (cameAt, activeAt) = (.now, nil) }

    @objc func becameActive() { activeAt = .now }

    /// What the tabs did on becoming active, in milliseconds. The rest is iOS bringing the app forward (`system`), the
    /// screens hearing of it (`screens`), and `drawn` after, until the main thread is free again. Says nothing at
    /// launch, which `LaunchWait` times, or after a glance at Control Center, which never leaves Topset.
    func handled(tabs: Double, alert: Double, run: Double) {
        guard let cameAt else { return }
        self.cameAt = nil
        let handledAt = ContinuousClock.now
        // SwiftUI can tell the tabs before iOS posts that the app is active: then all of the wait was iOS's.
        let began = handledAt - .milliseconds(tabs + alert + run)
        let active = min(activeAt ?? began, began)
        let system = CrashReporting.milliseconds(active - cameAt)
        let screens = CrashReporting.milliseconds(began - active)
        // The next turn of the main thread comes once this one is drawn.
        Task {
            let steps: KeyValuePairs<StaticString, Double> = [
                "system": system, "screens": screens, "tabs": tabs, "alert": alert, "run": run,
                "drawn": Self.milliseconds(since: handledAt),
            ]
            Diagnostics.timing(
                "came back", area: "app",
                Wait(ms: Self.milliseconds(since: cameAt), budget: Budget.hang, steps: steps), PhoneStrain.now)
        }
    }

    private static func milliseconds(since moment: ContinuousClock.Instant) -> Double {
        CrashReporting.milliseconds(ContinuousClock.now - moment)
    }
}
