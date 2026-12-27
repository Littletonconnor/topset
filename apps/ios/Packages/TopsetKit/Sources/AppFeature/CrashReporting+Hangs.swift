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
        return firstOpen.hasOpened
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
    private let opened = Mutex(false)

    init(launchedAt: Date = .now) {
        self.launchedAt = launchedAt
        super.init()
    }

    var hasOpened: Bool { opened.withLock { $0 } }

    @MainActor
    func watch(_ center: NotificationCenter = .default) {
        center.addObserver(
            self, selector: #selector(open), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func open() {
        let isFirst = opened.withLock { opened in
            defer { opened = true }
            return !opened
        }
        // Noted before the screen is drawn, so a hang while it draws has it among its steps.
        if isFirst { Diagnostics.note("app brought on screen", area: "app") }
    }
}
