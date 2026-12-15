import StoreKit

/// What the app and its widget extension both report crashes with: the
/// Sentry project's client key, and the environment a build reports under.
/// Each process starts Sentry itself; this is the part they share.
public nonisolated enum CrashReportingKey {
    /// The Sentry project's client key. It is built to ship inside apps: it
    /// can send events to the project and read nothing. Empty turns reporting off.
    public static let dsn = "https://90b5f7baa66ef59b5ea982d6a79436ce@o297905.ingest.us.sentry.io/4512587342479360"

    /// TestFlight and App Store builds are the same binary, so only the App
    /// Store can say which one is running: "production" for the App Store,
    /// "testflight", or "development" for a build Xcode installed.
    public static func environment(for environment: AppStore.Environment) -> String {
        switch environment {
        case .production: "production"
        case .sandbox: "testflight"
        case .xcode: "development"
        default: environment.rawValue
        }
    }
}
