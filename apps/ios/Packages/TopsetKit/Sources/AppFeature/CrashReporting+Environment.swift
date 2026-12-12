import Foundation
import Sentry
import Store
import StoreKit

/// Which builds a report came from. TestFlight and App Store builds are the
/// same binary, so only the App Store can say which one is running: it does
/// so a moment after launch, and every report from then on is tagged with
/// the answer, which the next launch starts from.
extension CrashReporting {
    /// "production" for the App Store, "testflight", or "development" for a
    /// build Xcode installed.
    nonisolated static func name(for environment: AppStore.Environment) -> String {
        switch environment {
        case .production: "production"
        case .sandbox: "testflight"
        case .xcode: "development"
        default: environment.rawValue
        }
    }

    /// Asks the App Store where this build came from, off the main thread,
    /// then tags reports with it and keeps it for the next launch.
    static func confirmEnvironment() {
        Task.detached(priority: .utility) {
            guard let transaction = try? await AppTransaction.shared else { return }
            let name = name(for: transaction.unsafePayloadValue.environment)
            UserDefaults.standard.set(name, forKey: Diagnostics.distributionKey)
            SentrySDK.configureScope { scope in scope.setEnvironment(name) }
        }
    }

    /// A duration in milliseconds, for a launch note.
    nonisolated static func milliseconds(_ duration: Duration) -> Double {
        let (seconds, attoseconds) = duration.components
        return Double(seconds) * 1000 + Double(attoseconds) / 1e15
    }
}
