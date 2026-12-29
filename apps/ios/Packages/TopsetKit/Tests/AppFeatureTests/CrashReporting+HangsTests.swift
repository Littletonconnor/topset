import Foundation
import Sentry
import Store
import Testing
import UIKit

@testable import AppFeature

@Suite("Which hangs are reported")
struct CrashReportingHangsTests {
    @Test("a hang is sent once Topset has been on screen, not from a launch nobody sees")
    func unseenHang() {
        let center = NotificationCenter()
        let firstOpen = FirstOpen()
        firstOpen.watch(center)
        let hang = Self.hang(at: .now)
        center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        #expect(!CrashReporting.isSent(hang, hangSeconds: 1, firstOpen: firstOpen, sent: HangCount()))
        center.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        #expect(CrashReporting.isSent(hang, hangSeconds: 1, firstOpen: firstOpen, sent: HangCount()))
    }

    @Test("a hang kept from the last launch with no steps, and anything that isn't a hang, is always sent")
    func alwaysSent() {
        let firstOpen = FirstOpen()
        let kept = Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60))
        #expect(CrashReporting.isSent(kept, hangSeconds: 1, firstOpen: firstOpen, sent: HangCount()))
        #expect(CrashReporting.isSent(Event(level: .error), hangSeconds: 1, firstOpen: firstOpen, sent: HangCount()))
    }

    @Test("a hang kept from a launch that went to the background unseen is not sent")
    func keptUnseen() {
        let firstOpen = FirstOpen()
        let kept = Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60))
        func isSent(_ steps: [String]) -> Bool {
            kept.breadcrumbs = Self.crumbs(steps)
            return CrashReporting.isSent(kept, hangSeconds: 1, firstOpen: firstOpen, sent: HangCount())
        }
        #expect(!isSent(["crash reporting started", "tabs opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "app backgrounded", "app brought on screen"]))
        #expect(isSent(["crash reporting started", "app opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "tabs opened"]))
        // The launch is no longer among the steps, so an earlier opening may be missing too.
        #expect(isSent(["set logged", "app backgrounded"]))
    }

    @Test("a hang counted from before an unseen launch was opened is not sent, and one after it is")
    func openedLater() {
        let openedAt = Date.now.addingTimeInterval(80)
        let firstOpen = FirstOpen(openedAt: openedAt)
        func isSent(after seconds: TimeInterval, _ steps: [String]) -> Bool {
            let hang = Self.hang(at: openedAt.addingTimeInterval(seconds))
            hang.breadcrumbs = Self.crumbs(steps)
            return CrashReporting.isSent(hang, hangSeconds: 1, firstOpen: firstOpen, sent: HangCount())
        }
        let unseen = ["crash reporting started", "app backgrounded", "app brought on screen", "app opened"]
        #expect(!isSent(after: 0.8, unseen))
        #expect(isSent(after: 1.2, unseen))
        // Someone was looking from the start, so a slow start counts, closed again since or not.
        #expect(isSent(after: 0.8, ["crash reporting started", "app brought on screen", "app opened"]))
        #expect(isSent(after: 0.8, ["crash reporting started", "app brought on screen", "app backgrounded"]))
    }

    @Test("a hang the app was left during is not sent, and one from before or after is")
    func leftDuring() {
        let now = Date.now
        func isSent(leftAfter seconds: TimeInterval) -> Bool {
            let firstOpen = FirstOpen(
                launchedAt: now.addingTimeInterval(-60), openedAt: now.addingTimeInterval(-59),
                leftAt: now.addingTimeInterval(seconds))
            return CrashReporting.isSent(
                Self.hang(at: now), hangSeconds: 0.25, firstOpen: firstOpen, sent: HangCount())
        }
        #expect(!isSent(leftAfter: 1))
        #expect(isSent(leftAfter: -5))
    }

    @Test("the last time the app stopped being in use is remembered")
    func left() {
        let center = NotificationCenter()
        let firstOpen = FirstOpen()
        firstOpen.watch(center)
        #expect(firstOpen.leftAt == nil)
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        #expect(firstOpen.leftAt != nil)
    }

    @Test("a hang names its screen and is grouped by it; anything else is left as it was")
    func screens() {
        let hang = Self.hang(at: .now)
        CrashReporting.nameScreen("calendar", on: hang)
        #expect(hang.tags?["screen"] == "calendar")
        #expect(hang.fingerprint == ["{{ default }}", "calendar"])
        let crash = Event(level: .fatal)
        CrashReporting.nameScreen("calendar", on: crash)
        #expect(crash.tags == nil && crash.fingerprint == nil)
    }

    @Test("a phone that keeps freezing sends its first few hangs, and every crash")
    func fewPerLaunch() {
        let firstOpen = FirstOpen(openedAt: .now)
        let sent = HangCount()
        let hangs = (0..<8).filter { _ in
            CrashReporting.isSent(Self.hang(at: .now), hangSeconds: 0.25, firstOpen: firstOpen, sent: sent)
        }
        #expect(hangs.count == HangCount.most)
        #expect(CrashReporting.isSent(Event(level: .fatal), hangSeconds: 0.25, firstOpen: firstOpen, sent: sent))
    }

    @Test("testers' phones say what held the screen for any freeze a lifter feels, the App Store's from a second on")
    func threshold() {
        #expect(CrashReporting.hangSeconds(in: "testflight") == 0.25)
        #expect(CrashReporting.hangSeconds(in: "production") == 1)
    }

    /// A hang as the SDK reports one.
    private static func hang(at date: Date) -> Event {
        let event = Event(level: .error)
        event.timestamp = date
        let exception = Exception(value: "App hanging", type: "App Hang Fully Blocked")
        exception.mechanism = Mechanism(type: "AppHang")
        event.exceptions = [exception]
        return event
    }

    /// The steps an event arrives with.
    private static func crumbs(_ steps: [String]) -> [Breadcrumb] {
        steps.map { step in
            let crumb = Breadcrumb(level: .info, category: "app")
            crumb.message = step
            return crumb
        }
    }
}
