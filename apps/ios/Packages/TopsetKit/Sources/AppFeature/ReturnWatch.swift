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

    init(center: NotificationCenter = .default) {
        super.init()
        center.addObserver(
            self, selector: #selector(cameOnScreen), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc func cameOnScreen() { cameAt = .now }

    /// What the tabs did on becoming active, in milliseconds. The rest is iOS and the screens: `before` them, and
    /// `drawn` after, until the main thread is free again. Says nothing at launch, which `LaunchWait` times, or after
    /// a glance at Control Center, which never leaves Topset.
    func handled(tabs: Double, alert: Double, run: Double) {
        guard let cameAt else { return }
        self.cameAt = nil
        let before = Self.milliseconds(since: cameAt) - tabs - alert - run
        let handledAt = ContinuousClock.now
        // The next turn of the main thread comes once this one is drawn.
        Task {
            let steps: KeyValuePairs<StaticString, Double> = [
                "before": before, "tabs": tabs, "alert": alert, "run": run,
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
