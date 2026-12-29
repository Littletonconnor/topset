import Dispatch
import Foundation
import Sentry
import Store
import Testing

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

    @Test("a report says its place is not kept, so Sentry never looks one up, signed in or not")
    func noPlace() throws {
        let send = try #require(CrashReporting.options(dsn: dsn)?.beforeSend)
        #expect(send(Event(level: .error))?.user?.geo?.region == "not kept")
        let signedIn = Event(level: .error)
        signedIn.user = User(userId: "ath_1")
        let sent = try #require(send(signedIn)?.user)
        #expect(sent.userId == "ath_1" && sent.geo?.region == "not kept" && sent.geo?.city == nil)
        #expect(CrashReporting.withoutPlace(User(userId: "ath_1")).geo?.region == "not kept")
    }

    @Test("taps are traced, screens and files are not, and hangs are timed as the build's environment says")
    func runtime() throws {
        let options = try #require(CrashReporting.options(dsn: dsn, environment: "testflight"))
        #expect(options.tracesSampleRate?.doubleValue == 1)
        #expect(options.enableAutoPerformanceTracing)
        #expect(!options.enableUIViewControllerTracing)
        #expect(!options.enableFileIOTracing)
        #expect(!options.enableCoreDataTracing)
        #expect(options.appHangTimeoutInterval == 0.25)
        #expect(CrashReporting.options(dsn: dsn, environment: "production")?.appHangTimeoutInterval == 1)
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
