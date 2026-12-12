import Sentry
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

    @Test("no performance tracing")
    func noTracing() throws {
        let options = try #require(CrashReporting.options(dsn: dsn))
        #expect(options.tracesSampleRate == nil)
        #expect(!options.enableAutoPerformanceTracing)
    }
}
