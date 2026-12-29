import Foundation
import Sentry
import Store
import Synchronization
import UIKit

extension CrashReporting {
    /// Whether Topset has been on screen since it started.
    nonisolated static let firstOpen = FirstOpen()

    /// How long the main thread is held before the SDK writes down the code that was holding it. Testers' phones
    /// report every freeze a lifter can feel, because without that code a freeze says only where, never why. A build
    /// from the App Store reports from a second on, so a crowd of phones can't use up the month's reports.
    nonisolated static func hangSeconds(in environment: String) -> TimeInterval {
        environment == "production" ? 1 : Budget.hang / 1000
    }

    /// The hangs sent since the app started.
    nonisolated static let hangsSent = HangCount()

    /// Whether a report goes to Sentry: all of them but a hang nobody saw, and those past the first few of a launch.
    /// One that goes says so to `Diagnostics`, which then doesn't raise the same freeze without its code.
    nonisolated static func isSent(
        _ event: Event, hangSeconds: TimeInterval, firstOpen: FirstOpen = firstOpen, sent: HangCount = hangsSent
    ) -> Bool {
        guard event.exceptions?.first?.mechanism?.type == "AppHang" else { return true }
        guard wasSeen(event, hangSeconds: hangSeconds, firstOpen: firstOpen), !wasLeft(event, firstOpen: firstOpen),
            sent.hasRoom()
        else { return false }
        Diagnostics.toldBySDK()
        return true
    }

    /// Whether the app stopped being in use after the hang was noticed. iOS draws no frames for it then, and the SDK
    /// counts that as the hang going on: a glance at a notification for 11 s was an 11 s hang. The freeze before it, if
    /// a lifter could feel one, is raised by `SlowWatch`, which times the main thread itself.
    nonisolated private static func wasLeft(_ event: Event, firstOpen: FirstOpen) -> Bool {
        guard let happened = event.timestamp, happened >= firstOpen.launchedAt, let leftAt = firstOpen.leftAt else {
            return false
        }
        return leftAt > happened
    }

    /// Says which screen a hang held up, and keeps each screen's hangs apart: many have none of Topset's code in their
    /// stack, and Sentry put those of every screen in one issue.
    nonisolated static func nameScreen(_ screen: String?, on event: Event) {
        guard let screen, event.exceptions?.first?.mechanism?.type == "AppHang" else { return }
        event.tags = (event.tags ?? [:]).merging(["screen": screen]) { _, new in new }
        event.fingerprint = ["{{ default }}", screen]
    }

    /// iOS also starts Topset with nobody looking, as when Health hands over a
    /// run, and drawing the first screen there can take seconds no lifter waits
    /// through. A hang older than this launch is one the last launch kept to
    /// send now, so its own steps say whether anyone was looking.
    nonisolated private static func wasSeen(_ event: Event, hangSeconds: TimeInterval, firstOpen: FirstOpen) -> Bool {
        if let happened = event.timestamp, happened < firstOpen.launchedAt { return !wasUnseen(event) }
        guard let openedAt = firstOpen.openedAt else { return false }
        return !beganUnseen(event, openedAt: openedAt, hangSeconds: hangSeconds)
    }

    /// Whether a hang was already being counted when a launch nobody saw first came on screen. iOS holds such an app
    /// still until it is opened, and the SDK counts the frames missed since as a hang. A lifter can only have waited
    /// from the opening on, which is less than a hang takes to be one.
    nonisolated private static func beganUnseen(_ event: Event, openedAt: Date, hangSeconds: TimeInterval) -> Bool {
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

/// How many hangs one launch may still send: a phone that freezes over and over says the same thing each time.
nonisolated final class HangCount: Sendable {
    static let most = 5
    private let count = Mutex(0)

    /// Counts one, unless there have been enough.
    func hasRoom() -> Bool {
        count.withLock { count in
            guard count < Self.most else { return false }
            count += 1
            return true
        }
    }
}

/// Remembers the first time the app comes on screen, and the last time it stopped being in use. The notification is
/// handled as it is posted: a task would wait for the main thread, behind the
/// hang holding it.
nonisolated final class FirstOpen: NSObject, Sendable {
    let launchedAt: Date
    private let opened: Mutex<Date?>
    private let left: Mutex<Date?>

    init(launchedAt: Date = .now, openedAt: Date? = nil, leftAt: Date? = nil) {
        self.launchedAt = launchedAt
        opened = Mutex(openedAt)
        left = Mutex(leftAt)
        super.init()
    }

    /// When the app first came on screen; nil while it hasn't.
    var openedAt: Date? { opened.withLock { $0 } }

    /// When the app last stopped being in use: closed, or under Control Center, a notification or a call.
    var leftAt: Date? { left.withLock { $0 } }

    @MainActor
    func watch(_ center: NotificationCenter = .default) {
        center.addObserver(
            self, selector: #selector(open), name: UIApplication.willEnterForegroundNotification, object: nil)
        center.addObserver(
            self, selector: #selector(leave), name: UIApplication.willResignActiveNotification, object: nil)
    }

    @objc private func leave() { left.withLock { $0 = .now } }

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
