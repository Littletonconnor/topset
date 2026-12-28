import Sentry
import Testing

@testable import Widgets

@Suite("WidgetCrashReporting")
struct WidgetCrashReportingTests {
    private let dsn = "https://public@o0.ingest.sentry.io/0"

    @Test("no key means no reporting")
    func noKey() {
        #expect(WidgetCrashReporting.options(dsn: "") == nil)
    }

    @Test("crashes go to the app's project, tagged TestFlight until the App Store answers")
    func target() throws {
        let options = try #require(WidgetCrashReporting.options(dsn: dsn))
        #expect(options.dsn == dsn)
        #expect(options.environment == "testflight")
        #expect(options.enableCrashHandler)
    }

    @Test("no hang, watchdog or trace reports, which a widget would raise falsely")
    func quiet() throws {
        let options = try #require(WidgetCrashReporting.options(dsn: dsn))
        #expect(!options.enableAppHangTracking)
        #expect(!options.enableWatchdogTerminationTracking)
        #expect(!options.enableAutoPerformanceTracing)
        #expect(options.tracesSampleRate == nil)
    }

    @Test("nothing about the lifter leaves the phone")
    func privacy() throws {
        let options = try #require(WidgetCrashReporting.options(dsn: dsn))
        #expect(!options.sendDefaultPii)
        #expect(options.beforeSend?(Event(level: .error))?.user?.geo?.region == "not kept")
        #expect(!options.attachScreenshot)
        #expect(!options.attachViewHierarchy)
        #expect(!options.enableNetworkBreadcrumbs)
        #expect(!options.enableCaptureFailedRequests)
        #expect(!options.enableNetworkTracking)
    }
}
