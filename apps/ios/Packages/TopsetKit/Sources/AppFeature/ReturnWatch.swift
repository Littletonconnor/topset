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
    /// How long the main thread worked before iOS said so, in milliseconds.
    private var busy = 0.0

    init(center: NotificationCenter = .default) {
        super.init()
        center.addObserver(
            self, selector: #selector(cameOnScreen), name: UIApplication.willEnterForegroundNotification, object: nil)
        center.addObserver(
            self, selector: #selector(becameActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc func cameOnScreen() { (cameAt, activeAt, busy) = (.now, nil, 0) }

    /// One turn of the main thread ended. Those while iOS brings the app forward are counted, no more of each than fell
    /// after it began.
    func wasBusy(_ ms: Double) {
        guard let cameAt, activeAt == nil else { return }
        busy += min(ms, Self.milliseconds(since: cameAt))
    }

    @objc func becameActive() {
        // The turn that hears it is still going on, and may be what kept iOS waiting.
        if activeAt == nil { wasBusy(SlowWatch.current.busySoFar) }
        activeAt = .now
    }

    /// What the tabs did on becoming active, in milliseconds. The rest is iOS bringing the app forward (`system`), the
    /// screens hearing of it (`screens`), and `drawn` after, until the main thread is free again. Says nothing at
    /// launch, which `LaunchWait` times, or after a glance at Control Center, which never leaves Topset.
    func handled(tabs: Double, alert: Double, run: Double) {
        guard let cameAt else { return }
        self.cameAt = nil
        let handledAt = ContinuousClock.now
        if activeAt == nil { busy += max(0, SlowWatch.current.busySoFar - tabs - alert - run) }
        // SwiftUI can tell the tabs before iOS posts that the app is active: then all of the wait was iOS's.
        let began = handledAt - .milliseconds(tabs + alert + run)
        let active = min(activeAt ?? began, began)
        let system = CrashReporting.milliseconds(active - cameAt)
        let screens = CrashReporting.milliseconds(began - active)
        // iOS plays its own animation first, with the main thread free. Only what the thread worked is Topset's.
        let idle = max(0, system - busy)
        let busy = min(busy, system)
        // The next turn of the main thread comes once this one is drawn.
        Task {
            let steps: KeyValuePairs<StaticString, Double> = [
                "system": system, "system_busy": busy, "screens": screens, "tabs": tabs, "alert": alert, "run": run,
                "drawn": Self.milliseconds(since: handledAt),
            ]
            Diagnostics.timing(
                "came back", area: "app",
                Wait(ms: Self.milliseconds(since: cameAt), budget: Budget.hang, steps: steps, system: idle),
                PhoneStrain.now)
        }
    }

    private static func milliseconds(since moment: ContinuousClock.Instant) -> Double {
        CrashReporting.milliseconds(ContinuousClock.now - moment)
    }
}
