import Activities
import Foundation
import Sentry
import StoreKit

/// Sends the widget extension's crashes to the same Sentry project as the
/// app. The extension is its own process, so the app's reporting never sees
/// it: without this, a widget or Live Activity that crashes just goes blank.
///
/// Only crashes are reported. The extension has no `Diagnostics` (it never
/// opens the database), its timeline runs are too short to trace, and Sentry
/// advises against hang tracking in widgets and Live Activities, which it
/// would report falsely. Reports carry nothing about the lifter, as in the app,
/// not even the city Sentry would look up from the address they come from.
public nonisolated enum WidgetCrashReporting {
    /// Starts reporting, once per extension process. Release builds only, as
    /// in the app.
    public static func start() {
        #if !DEBUG
            guard !SentrySDK.isEnabled, let options = options(dsn: CrashReportingKey.dsn) else { return }
            SentrySDK.start(options: options)
            confirmEnvironment()
        #endif
    }

    /// The settings the extension reports with, or nil when there is no key.
    /// Reports start tagged `testflight`, where every release build goes
    /// first, until the App Store says otherwise.
    static func options(dsn: String, environment: String = "testflight") -> Options? {
        guard !dsn.isEmpty else { return nil }
        let options = Options()
        options.dsn = dsn
        options.environment = environment
        options.enableCrashHandler = true
        // Nothing that identifies the lifter, and no network calls, whose
        // URLs carry their ids.
        options.sendDefaultPii = false
        options.attachScreenshot = false
        options.attachViewHierarchy = false
        options.beforeSend = { @Sendable event in
            let user = event.user ?? User()
            let place = Geo()
            place.region = "not kept"
            user.geo = place
            event.user = user
            return event
        }
        options.enableNetworkBreadcrumbs = false
        options.enableCaptureFailedRequests = false
        options.enableNetworkTracking = false
        // Hang tracking reports false hangs in widgets and Live Activities;
        // the system ends a slow timeline itself. Watchdog terminations and
        // traces belong to an app's lifecycle, which an extension lacks.
        options.enableAppHangTracking = false
        options.enableWatchdogTerminationTracking = false
        options.enableAutoPerformanceTracing = false
        options.tracesSampleRate = nil
        return options
    }

    /// Tags reports with the build's real environment once the App Store
    /// answers, off the main thread.
    static func confirmEnvironment() {
        Task.detached(priority: .utility) {
            guard let transaction = try? await AppTransaction.shared else { return }
            let name = CrashReportingKey.environment(for: transaction.unsafePayloadValue.environment)
            SentrySDK.configureScope { scope in scope.setEnvironment(name) }
        }
    }
}
