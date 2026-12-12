import Sentry

/// Sends crashes, app hangs and out-of-memory terminations from release builds
/// to Sentry, so a failure on a tester's phone arrives with a stack trace and
/// the build it came from, without anyone describing it.
///
/// Reports carry the stack, device model, iOS version and build, and nothing
/// about the lifter: no account, no IP address, no screenshots, no network
/// requests and no training data.
enum CrashReporting {
    /// The Sentry project's client key. It is built to ship inside apps: it
    /// can send events to the project and read nothing. Empty turns reporting off.
    static let dsn = "https://90b5f7baa66ef59b5ea982d6a79436ce@o297905.ingest.us.sentry.io/4512587342479360"

    /// Every release build goes to TestFlight until the app is on the App Store.
    static let environment = "testflight"

    /// Starts reporting. Called first at launch so a crash while the database
    /// opens is caught too. Debug builds never report, so a crash while
    /// developing in the Simulator stays in Xcode.
    static func start() {
        #if !DEBUG
            guard let options = options(dsn: dsn) else { return }
            SentrySDK.start(options: options)
        #endif
    }

    /// The settings reporting starts with, or nil when there is no key.
    static func options(dsn: String, environment: String = environment) -> Options? {
        guard !dsn.isEmpty else { return nil }
        let options = Options()
        options.dsn = dsn
        options.environment = environment
        // Nothing that identifies the lifter: no IP address or user, and no
        // pictures of a screen that shows their training.
        options.sendDefaultPii = false
        options.attachScreenshot = false
        options.attachViewHierarchy = false
        // Request URLs carry the lifter's ids, so network calls are left out
        // of breadcrumbs, failed-request events and performance spans.
        options.enableNetworkBreadcrumbs = false
        options.enableCaptureFailedRequests = false
        options.enableNetworkTracking = false
        // Crashes and hangs only. Performance tracing would spend the plan's
        // quota on data nobody reads yet.
        options.tracesSampleRate = nil
        options.enableAutoPerformanceTracing = false
        // On by default; named here because they are why reporting exists.
        options.enableCrashHandler = true
        options.enableAppHangTracking = true
        options.enableWatchdogTerminationTracking = true
        return options
    }
}
