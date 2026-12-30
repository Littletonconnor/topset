@_exported import Foundation
@_exported import FoundationGaps

public enum SentryLevel: Sendable { case debug, info, warning, error, fatal }
public final class Mechanism: NSObject {
    public let type: String
    public init(type: String) { self.type = type }
}
public final class Exception: NSObject {
    public var mechanism: Mechanism?
    public init(value: String?, type: String?) {}
}
public final class SentryMessage: NSObject {
    public let formatted: String
    public init(formatted: String) { self.formatted = formatted }
}
public final class Frame: NSObject {
    public var function: String?
    public var package: String?
    public var imageAddress: String?
    public var instructionAddress: String?
    public var inApp: NSNumber?
    public override init() {}
}
public final class SentryStacktrace: NSObject {
    public var frames: [Frame]
    public var registers: [String: String]
    public init(frames: [Frame], registers: [String: String]) { (self.frames, self.registers) = (frames, registers) }
}
public final class SentryThread: NSObject {
    public var threadId: NSNumber?
    public var name: String?
    public var stacktrace: SentryStacktrace?
    public var crashed: NSNumber?
    public var current: NSNumber?
    public var isMain: NSNumber?
    public init(threadId: NSNumber?) { self.threadId = threadId }
}
public final class Event: NSObject {
    public var level: SentryLevel
    public var message: SentryMessage?
    public var tags: [String: String]?
    public var fingerprint: [String]?
    public var extra: [String: Any]?
    public var exceptions: [Exception]?
    public var threads: [SentryThread]?
    public var breadcrumbs: [Breadcrumb]?
    public var user: User?
    public var timestamp: Date?
    public init(level: SentryLevel = .error) { self.level = level }
}
public final class Breadcrumb: NSObject {
    public var level: SentryLevel
    public var category: String
    public var message: String?
    public private(set) var data: [String: Any]?
    public init(level: SentryLevel, category: String) { (self.level, self.category) = (level, category) }
    public func setData(value: Any?, key: String) { data = (data ?? [:]).merging([key: value as Any]) { $1 } }
}
public final class Geo: NSObject {
    public var city: String?
    public var countryCode: String?
    public var region: String?
}
public final class User: NSObject {
    public var userId: String?
    public var geo: Geo?
    public override init() {}
    public init(userId: String) { self.userId = userId }
}
public final class Scope: NSObject { public func setEnvironment(_ name: String?) {} }
public struct SentryMetricKitOptions {
    public enum DiagnosticReport: Sendable { case cpuException, diskWriteException, appLaunch, hang, crash }
    public enum MetricReport: Sendable {
        case launchTimeToFirstDraw, launchOptimizedTimeToFirstDraw, launchResumeTime, responsivenessHangTime
        case animationHitchTimeRatio, memoryPeakUsage, memoryAverageSuspended, cpuCumulativeTime, gpuCumulativeTime
        case appTimeForeground, appTimeBackground, networkWifiDownload, networkWifiUpload, networkCellularDownload
        case networkCellularUpload, diskIOLogicalWrites, diskSpaceTotalUsed, exitForegroundNormal
        case exitForegroundMemoryResourceLimit, exitForegroundBadAccess, exitForegroundAbnormal
        case exitForegroundIllegalInstruction, exitForegroundWatchdog, exitBackgroundNormal
        case exitBackgroundMemoryResourceLimit, exitBackgroundCPUResourceLimit, exitBackgroundMemoryPressure
        case exitBackgroundBadAccess, exitBackgroundAbnormal, exitBackgroundIllegalInstruction, exitBackgroundWatchdog
        case exitBackgroundSuspendedWithLockedFile, exitBackgroundTaskTimeout
    }
    public var enabledDiagnosticReports: Set<DiagnosticReport> = []
    public var enabledMetricReports: Set<MetricReport> = []
}
public final class SentryExperimentalOptions: NSObject { public var metrickit = SentryMetricKitOptions() }
public final class Options: NSObject {
    public var dsn: String?
    public var environment = "production"
    public var sendDefaultPii = false
    public var attachScreenshot = false
    public var attachViewHierarchy = false
    public var enableNetworkBreadcrumbs = true
    public var enableCaptureFailedRequests = true
    public var enableNetworkTracking = true
    public var tracesSampleRate: NSNumber?
    public var enableAutoPerformanceTracing = true
    public var enableUIViewControllerTracing = true
    public var enableFileIOTracing = true
    public var enableCoreDataTracing = true
    public var enableCrashHandler = true
    public var enableAppHangTracking = true
    public var appHangTimeoutInterval: TimeInterval = 2
    public var enableWatchdogTerminationTracking = true
    public var beforeSend: (@Sendable (Event) -> Event?)?
    public let experimental = SentryExperimentalOptions()
}
public final class SentryLogger: NSObject, Sendable {
    public func info(_ body: String, attributes: [String: Any] = [:]) {}
    public func warn(_ body: String, attributes: [String: Any] = [:]) {}
    public func error(_ body: String, attributes: [String: Any] = [:]) {}
}
public final class SentrySDK: NSObject {
    public static var isEnabled: Bool { false }
    public static let logger = SentryLogger()
    public static func start(options: Options) {}
    @discardableResult public static func capture(event: Event) -> UUID { UUID() }
    public static func addBreadcrumb(_ crumb: Breadcrumb) {}
    public static func setUser(_ user: User?) {}
    public static func configureScope(_ callback: @escaping (Scope) -> Void) {}
    public static func crash() {}
    @available(*, deprecated, message: "App Hang tracking is deprecated and will be removed in v10.")
    public static func pauseAppHangTracking() {}
    @available(*, deprecated, message: "App Hang tracking is deprecated and will be removed in v10.")
    public static func resumeAppHangTracking() {}
}
