import Activities
import Foundation
import Sentry
import Store
import Synchronization

/// Sends crashes, app hangs, out-of-memory terminations and runtime issues
/// from release builds to Sentry, so a failure on a tester's phone arrives
/// with a stack trace and the build it came from, without anyone describing
/// it. Each tap goes too, so a slow one shows up as it happens.
///
/// Reports carry the stack, device model, iOS version and build, and nothing
/// about the lifter but their account id, once they sign in: no name, email,
/// IP address or place, no screenshots, no network requests and no training data.
enum CrashReporting {
    /// The Sentry project's client key, shared with the widget extension.
    static let dsn = CrashReportingKey.dsn

    /// What a report is tagged with before the App Store has said where the
    /// build came from: the last launch's answer, else TestFlight, where every
    /// release build goes first. `confirmEnvironment()` corrects it.
    static var environment: String { Diagnostics.distribution ?? "testflight" }

    /// Starts reporting, once the launch is over: starting takes the main thread for 50 to 190 ms, a sixth of what a
    /// lifter waited for Today. `ReportingStart` says when it goes first instead. Debug builds never report, so a crash
    /// while developing in the Simulator stays in Xcode.
    static func start() {
        #if !DEBUG
            guard !dsn.isEmpty else { return }
            firstOpen.watch()
            // What the launch logs waits here, in order, until there is somewhere to send it.
            queue.suspend()
            Diagnostics.install(sink)
            StallLooks.current.start()
            reporting.launch()
        #elseif targetEnvironment(simulator)
            // `scripts/xcode.sh openings` measures what starting costs a launch, with a key that reaches nobody.
            guard ProcessInfo.processInfo.arguments.contains("-TopsetTimesReporting"),
                let options = options(dsn: "https://nobody@127.0.0.1/1")
            else { return }
            SentrySDK.start(options: options)
        #endif
    }

    private static let reporting = ReportingStart {
        guard let options = options(dsn: dsn) else { return }
        let clock = ContinuousClock()
        let began = clock.now
        SentrySDK.start(options: options)
        queue.resume()
        Diagnostics.note("crash reporting started", area: "launch", ["ms": .double(milliseconds(clock.now - began))])
        confirmEnvironment()
    }

    /// Sends each issue as an error event and an error log, and each note
    /// as an info log and a breadcrumb on whatever event comes next. The
    /// Sentry calls run on one serial background queue, in the order they
    /// were made, so a note on the log-a-set path costs the main thread only
    /// the hand-off.
    static let sink = Diagnostics.Sink(
        issue: { issue in queue.async { send(event(for: issue), for: issue) } },
        note: { note in
            queue.async {
                SentrySDK.logger.info(note.message, attributes: attributes(for: note))
                if note.isStep { SentrySDK.addBreadcrumb(breadcrumb(for: note)) }
            }
        },
        account: { id in
            // Without an account the SDK goes back to the random number it made for this install.
            queue.async { SentrySDK.setUser(id.map { withoutPlace(User(userId: $0)) }) }
        },
        crash: { SentrySDK.crash() },
        slow: { issue, moment in
            queue.async { send(event(for: issue, looks: StallLooks.current.looks(during: moment)), for: issue) }
        }
    )

    /// An issue as an error event, and as a log that can be counted beside the rest.
    nonisolated private static func send(_ event: Event, for issue: Diagnostics.Issue) {
        SentrySDK.capture(event: event)
        let attributes = attributes(for: issue)
        if issue.isWarning {
            SentrySDK.logger.warn(String("issue reported"), attributes: attributes)
        } else {
            SentrySDK.logger.error(String("issue reported"), attributes: attributes)
        }
    }

    /// Where the sink's Sentry calls run.
    nonisolated static let queue = DispatchQueue(label: "app.topset.crash-reporting", qos: .utility)

    /// A note's attributes as Sentry log attributes, with its area.
    nonisolated static func attributes(for note: Diagnostics.Note) -> [String: Any] {
        var attributes: [String: Any] = note.attributes.mapValues(\.sentryValue)
        attributes["area"] = note.area
        return attributes
    }

    /// An issue's fields as Sentry log attributes.
    nonisolated static func attributes(for issue: Diagnostics.Issue) -> [String: Any] {
        var attributes: [String: Any] = ["area": issue.area, "kind": issue.kind]
        if let code = issue.code { attributes["code"] = code }
        if let detail = issue.detail { attributes["path"] = detail }
        if let ms = issue.ms { attributes["ms"] = ms }
        return attributes
    }

    /// A note as a step in the trail an event arrives with.
    nonisolated static func breadcrumb(for note: Diagnostics.Note) -> Breadcrumb {
        let crumb = Breadcrumb(level: .info, category: note.area)
        crumb.message = note.message
        for (key, value) in note.attributes { crumb.setData(value: value.sentryValue, key: key) }
        return crumb
    }

    /// The event an issue becomes: its title names the kind and area, and its
    /// fingerprint keeps each kind in each area as one Sentry issue.
    nonisolated static func event(for issue: Diagnostics.Issue) -> Event {
        let event = Event(level: issue.isWarning ? .warning : .error)
        let code = issue.code.map { " \($0)" } ?? ""
        event.message = SentryMessage(formatted: "\(issue.kind)\(code) in \(issue.area)")
        event.tags = ["area": issue.area, "kind": issue.kind]
        event.fingerprint = [issue.area, issue.kind, issue.code.map { String($0) } ?? "-"]
        var extra: [String: Any] = [:]
        if let detail = issue.detail { extra["path"] = detail }
        if let ms = issue.ms { extra["ms"] = ms }
        if !extra.isEmpty { event.extra = extra }
        return event
    }

    /// The user a report names, with its place taken. Sentry looks up the city of whoever sends a report from the
    /// address it came from, even with addresses left out, unless the report already says where that is.
    nonisolated static func withoutPlace(_ user: User) -> User {
        let place = Geo()
        place.region = "not kept"
        user.geo = place
        return user
    }

    /// The settings reporting starts with, or nil when there is no key.
    static func options(dsn: String, environment: String = environment) -> Options? {
        guard !dsn.isEmpty else { return nil }
        let options = Options()
        options.dsn = dsn
        options.environment = environment
        // The SDK adds nothing about the lifter by itself: no IP address, and no
        // pictures of a screen that shows their training.
        options.sendDefaultPii = false
        options.attachScreenshot = false
        options.attachViewHierarchy = false
        // Request URLs carry the lifter's ids, so network calls are left out
        // of breadcrumbs, failed-request events and performance spans.
        options.enableNetworkBreadcrumbs = false
        options.enableCaptureFailedRequests = false
        options.enableNetworkTracking = false
        // Every tap is traced. One lifter's
        // traffic is far inside the plan's span quota.
        options.tracesSampleRate = NSNumber(value: 1.0)
        options.enableAutoPerformanceTracing = true
        // Screen tracing patches every view controller and file tracing every
        // file read, both on the way to the first frame. SwiftUI screens have
        // sent no screen or app start trace, so the launch pays for nothing.
        options.enableUIViewControllerTracing = false
        options.enableFileIOTracing = false
        // Database tracing writes down the whole main thread's stack at every read while a tap is traced, so a tap
        // that made 119 reads paid for 119 stacks. A freeze's own report says which reads held it up.
        options.enableCoreDataTracing = false
        // On by default; named here because they are why reporting exists.
        options.enableCrashHandler = true
        options.enableAppHangTracking = true
        // Only for a freeze the app never came out of: `SlowWatch` reports the rest, with what ran all through each.
        options.appHangTimeoutInterval = 1
        options.enableWatchdogTerminationTracking = true
        // The SDK calls this off the main thread.
        options.beforeSend = { @Sendable event in
            // Before the lifter signs in, the SDK has put only its random number for this install here.
            event.user = CrashReporting.withoutPlace(event.user ?? User())
            return CrashReporting.isSent(event) ? event : nil
        }
        addSystemReports(to: options)
        return options
    }
}

extension Diagnostics.Value {
    /// The plain value Sentry stores.
    nonisolated var sentryValue: Any {
        switch self {
        case .int(let value): value
        case .double(let value): value
        case .bool(let value): value
        case .name(let value): value
        }
    }
}
