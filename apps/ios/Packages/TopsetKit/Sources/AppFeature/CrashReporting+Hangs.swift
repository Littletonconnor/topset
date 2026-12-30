import Foundation
import Sentry
import Store
import Synchronization
import UIKit

extension CrashReporting {
    /// Whether Topset has been on screen since it started.
    nonisolated static let firstOpen = FirstOpen()

    /// Whether a report goes to Sentry: all of them but the SDK's of a freeze the app came out of, and one nobody saw.
    /// The SDK looks once, when the freeze has gone on for a while. `SlowWatch` reports the same one with everything
    /// that ran in it. Only the SDK can tell of a freeze that ended the app, which it does at the next launch.
    ///
    /// iOS also starts Topset with nobody looking, as when Health hands over a run, and drawing the first screen there
    /// can take seconds no lifter waits through. The hang's own steps say whether anyone was.
    nonisolated static func isSent(_ event: Event, firstOpen: FirstOpen = firstOpen) -> Bool {
        guard event.exceptions?.first?.mechanism?.type == "AppHang" else { return true }
        guard let happened = event.timestamp, happened < firstOpen.launchedAt else { return false }
        return !wasUnseen(event)
    }

    /// Whether the event's steps, all of them from the launch on, show an app that went to the background without ever
    /// coming on screen. Without the launch among them, older steps were dropped and the answer is unknown.
    nonisolated private static func wasUnseen(_ event: Event) -> Bool {
        let steps = Set((event.breadcrumbs ?? []).compactMap(\.message))
        return steps.isSuperset(of: ["crash reporting started", "app backgrounded"])
            && steps.isDisjoint(with: ["app brought on screen", "app opened"])
    }
}

/// Remembers the first time the app comes on screen. The notification is
/// handled as it is posted: a task would wait for the main thread, behind the
/// hang holding it.
nonisolated final class FirstOpen: NSObject, Sendable {
    let launchedAt: Date
    private let opened: Mutex<Date?>

    init(launchedAt: Date = .now, openedAt: Date? = nil) {
        self.launchedAt = launchedAt
        opened = Mutex(openedAt)
        super.init()
    }

    /// When the app first came on screen; nil while it hasn't.
    var openedAt: Date? { opened.withLock { $0 } }

    @MainActor
    func watch(_ center: NotificationCenter = .default) {
        center.addObserver(
            self, selector: #selector(open), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func open() {
        let isFirst = opened.withLock { opened in
            guard opened == nil else { return false }
            opened = .now
            return true
        }
        // Noted before the screen is drawn, so a hang while it draws has it among its steps.
        if isFirst { Diagnostics.note("app brought on screen", area: "app") }
    }
}
