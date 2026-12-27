import Foundation
import Sentry
import Store
import Synchronization
import UIKit

extension CrashReporting {
    /// Whether Topset has been on screen since it started.
    nonisolated static let firstOpen = FirstOpen()

    /// Whether a report goes to Sentry: all of them but a hang nobody saw.
    /// iOS also starts Topset with nobody looking, as when Health hands over a
    /// run, and drawing the first screen there can take seconds no lifter waits
    /// through. A hang older than this launch is one the last launch kept to
    /// send now, so its own steps say whether anyone was looking.
    nonisolated static func isSent(_ event: Event, firstOpen: FirstOpen = firstOpen) -> Bool {
        guard event.exceptions?.first?.mechanism?.type == "AppHang" else { return true }
        if let happened = event.timestamp, happened < firstOpen.launchedAt { return !wasUnseen(event) }
        guard let openedAt = firstOpen.openedAt else { return false }
        return !beganUnseen(event, openedAt: openedAt)
    }

    /// Whether a hang was already being counted when a launch nobody saw first came on screen. iOS holds such an app
    /// still until it is opened, and the SDK counts the frames missed since as a hang. A lifter can only have waited
    /// from the opening on, which is under the second a hang takes to be one.
    nonisolated private static func beganUnseen(_ event: Event, openedAt: Date) -> Bool {
        let steps = (event.breadcrumbs ?? []).compactMap(\.message)
        guard let happened = event.timestamp, let opened = steps.firstIndex(of: "app brought on screen"),
            steps[..<opened].contains("app backgrounded")
        else { return false }
        return happened < openedAt.addingTimeInterval(hangSeconds)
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
