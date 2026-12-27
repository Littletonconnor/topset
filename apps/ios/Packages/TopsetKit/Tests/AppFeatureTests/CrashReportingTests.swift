import Dispatch
import Foundation
import Sentry
import Store
import Testing
import UIKit

@testable import AppFeature

@Suite("CrashReporting")
struct CrashReportingTests {
    private let dsn = "https://public@o0.ingest.sentry.io/0"

    @Test("no key means no reporting")
    func noKey() {
        #expect(CrashReporting.options(dsn: "") == nil)
    }

    @Test("reports go to the key's project, tagged with the environment")
    func target() throws {
        let options = try #require(CrashReporting.options(dsn: dsn, environment: "testflight"))
        #expect(options.dsn == dsn)
        #expect(options.environment == "testflight")
    }

    @Test("crashes, hangs and out-of-memory terminations are reported")
    func failures() throws {
        let options = try #require(CrashReporting.options(dsn: dsn))
        #expect(options.enableCrashHandler)
        #expect(options.enableAppHangTracking)
        #expect(options.enableWatchdogTerminationTracking)
    }

    @Test("nothing about the lifter leaves the phone")
    func privacy() throws {
        let options = try #require(CrashReporting.options(dsn: dsn))
        #expect(!options.sendDefaultPii)
        #expect(!options.attachScreenshot)
        #expect(!options.attachViewHierarchy)
        #expect(!options.enableNetworkBreadcrumbs)
        #expect(!options.enableCaptureFailedRequests)
        #expect(!options.enableNetworkTracking)
    }

    @Test("taps are traced, screens and files are not, and a one-second hang is reported")
    func runtime() throws {
        let options = try #require(CrashReporting.options(dsn: dsn))
        #expect(options.tracesSampleRate?.doubleValue == 1)
        #expect(options.enableAutoPerformanceTracing)
        #expect(!options.enableUIViewControllerTracing)
        #expect(!options.enableFileIOTracing)
        #expect(options.appHangTimeoutInterval == 1)
    }

    @Test("a hang is sent once Topset has been on screen, not from a launch nobody sees")
    func unseenHang() {
        let center = NotificationCenter()
        let firstOpen = FirstOpen()
        firstOpen.watch(center)
        let hang = Self.hang(at: .now)
        center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        #expect(!CrashReporting.isSent(hang, firstOpen: firstOpen))
        center.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        #expect(CrashReporting.isSent(hang, firstOpen: firstOpen))
    }

    @Test("a hang kept from the last launch with no steps, and anything that isn't a hang, is always sent")
    func alwaysSent() {
        let firstOpen = FirstOpen()
        let kept = Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60))
        #expect(CrashReporting.isSent(kept, firstOpen: firstOpen))
        #expect(CrashReporting.isSent(Event(level: .error), firstOpen: firstOpen))
    }

    @Test("a hang kept from a launch that went to the background unseen is not sent")
    func keptUnseen() {
        let firstOpen = FirstOpen()
        let kept = Self.hang(at: firstOpen.launchedAt.addingTimeInterval(-60))
        func isSent(_ steps: [String]) -> Bool {
            kept.breadcrumbs = steps.map { step in
                let crumb = Breadcrumb(level: .info, category: "app")
                crumb.message = step
                return crumb
            }
            return CrashReporting.isSent(kept, firstOpen: firstOpen)
        }
        #expect(!isSent(["crash reporting started", "tabs opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "app backgrounded", "app brought on screen"]))
        #expect(isSent(["crash reporting started", "app opened", "app backgrounded"]))
        #expect(isSent(["crash reporting started", "tabs opened"]))
        // The launch is no longer among the steps, so an earlier opening may be missing too.
        #expect(isSent(["set logged", "app backgrounded"]))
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

    @Test("a runtime issue becomes one Sentry issue per kind and area, titled by both")
    func issueEvent() {
        let issue = Diagnostics.Issue(area: "sync.putSession", kind: "APIError.rejected", code: 422)
        let event = CrashReporting.event(for: issue)
        #expect(event.level == .error)
        #expect(event.message?.formatted == "APIError.rejected 422 in sync.putSession")
        #expect(event.fingerprint == ["sync.putSession", "APIError.rejected", "422"])
        #expect(event.tags?["area"] == "sync.putSession")
    }

    @Test("something slow is a warning, to work through rather than to wake up for")
    func slowEvent() {
        let issue = Diagnostics.Issue(area: "workout", kind: "Slow: set logged", code: nil, isWarning: true)
        let event = CrashReporting.event(for: issue)
        #expect(event.level == .warning)
        #expect(event.message?.formatted == "Slow: set logged in workout")
    }

    @Test("a decoding issue carries its key path")
    func decodingEvent() {
        let issue = Diagnostics.Issue(area: "proposal.decode", kind: "DecodingError", code: nil, detail: "days.[1]")
        let event = CrashReporting.event(for: issue)
        #expect(event.fingerprint == ["proposal.decode", "DecodingError", "-"])
        #expect(event.extra?["path"] as? String == "days.[1]")
    }

    @Test("a note becomes a log with its area and a breadcrumb with its attributes")
    func noteLog() {
        let note = Diagnostics.Note(
            area: "sync", message: "sync finished", attributes: ["sent": .int(3), "remaining": .int(0)])
        let attributes = CrashReporting.attributes(for: note)
        #expect(attributes["area"] as? String == "sync")
        #expect(attributes["sent"] as? Int == 3)
        let crumb = CrashReporting.breadcrumb(for: note)
        #expect(crumb.category == "sync")
        #expect(crumb.message == "sync finished")
        #expect(crumb.data?["remaining"] as? Int == 0)
    }

    @Test("the real sink hands a note off in under 100 µs, so logging a set stays within budget")
    func sinkCost() throws {
        let note = Diagnostics.Note(
            area: "workout", message: "set logged", attributes: ["via": .name("row"), "rest_seconds": .int(120)])
        let count = 1_000
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in
            let took = clock.measure { for _ in 0..<count { CrashReporting.sink.note(note) } }
            CrashReporting.queue.sync {}
            return took / count
        }
        let fastest = try #require(times.min())
        #expect(fastest < .microseconds(100), "a note took \(fastest)")
    }

    @Test("a launch note's duration reads in milliseconds")
    func milliseconds() {
        #expect(CrashReporting.milliseconds(.milliseconds(12)) == 12)
        #expect(CrashReporting.milliseconds(.microseconds(1_500)) == 1.5)
    }

    @Test("the reporter can end the app for a test crash")
    func testCrash() {
        #expect(CrashReporting.sink.crash != nil)
    }
}
