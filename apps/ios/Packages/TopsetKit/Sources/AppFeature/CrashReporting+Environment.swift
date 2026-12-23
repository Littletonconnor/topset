import Activities
import Foundation
import Sentry
import Store
import StoreKit

/// Which builds a report came from. TestFlight and App Store builds are the
/// same binary, so only the App Store can say which one is running: it does
/// so a moment after launch, and every report from then on is tagged with
/// the answer, which the next launch starts from.
extension CrashReporting {
    /// Asks the App Store where this build came from, off the main thread,
    /// then tags reports with it and keeps it for the next launch.
    static func confirmEnvironment() {
        Task.detached(priority: .utility) {
            guard let transaction = try? await AppTransaction.shared else { return }
            let name = CrashReportingKey.environment(for: transaction.unsafePayloadValue.environment)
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

extension CrashReporting {
    /// The daily figures iOS keeps about the app, for every phone and not only
    /// while something is being looked into: launch and hang times, dropped
    /// frames, memory, CPU, network, disk and how the app was closed.
    /// iOS also reports what it stopped or slowed: a launch too slow, and too
    /// much CPU or disk. Hangs, crashes and memory kills are left out there,
    /// because the SDK reports those itself, with the steps before them.
    static func addSystemReports(to options: Options) {
        options.experimental.metrickit.enabledDiagnosticReports = [.cpuException, .diskWriteException, .appLaunch]
        options.experimental.metrickit.enabledMetricReports = [
            .launchTimeToFirstDraw, .launchOptimizedTimeToFirstDraw, .launchResumeTime, .responsivenessHangTime,
            .animationHitchTimeRatio, .memoryPeakUsage, .memoryAverageSuspended, .cpuCumulativeTime,
            .gpuCumulativeTime, .appTimeForeground, .appTimeBackground, .networkWifiDownload, .networkWifiUpload,
            .networkCellularDownload, .networkCellularUpload, .diskIOLogicalWrites, .diskSpaceTotalUsed,
            .exitForegroundNormal, .exitForegroundMemoryResourceLimit, .exitForegroundBadAccess,
            .exitForegroundAbnormal, .exitForegroundIllegalInstruction, .exitForegroundWatchdog, .exitBackgroundNormal,
            .exitBackgroundMemoryResourceLimit, .exitBackgroundCPUResourceLimit, .exitBackgroundMemoryPressure,
            .exitBackgroundBadAccess, .exitBackgroundAbnormal, .exitBackgroundIllegalInstruction,
            .exitBackgroundWatchdog, .exitBackgroundSuspendedWithLockedFile, .exitBackgroundTaskTimeout,
        ]
    }
}
