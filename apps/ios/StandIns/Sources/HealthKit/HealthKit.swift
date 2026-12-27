@_exported import Foundation
@_exported import FoundationGaps

public let HKMetadataKeyExternalUUID = "ExternalUUID"
public let HKMetadataKeyWorkoutBrandName = "WorkoutBrandName"
public let HKMetadataKeySyncIdentifier = "SyncIdentifier"
public let HKMetadataKeySyncVersion = "SyncVersion"
public let HKMetadataKeySwimmingLocationType = "SwimmingLocationType"
public let HKMetadataKeyIndoorWorkout = "IndoorWorkout"
public let HKMetadataKeyElevationAscended = "ElevationAscended"
public let HKObjectQueryNoLimit = 0

public enum HKQuantityTypeIdentifier: Sendable {
    case heartRate, activeEnergyBurned, heartRateVariabilitySDNN, restingHeartRate, bodyMass, waistCircumference
    case bodyFatPercentage, distanceWalkingRunning, distanceCycling, distanceRowing, distanceSwimming
    case distanceCrossCountrySkiing, stepCount
}
public enum HKCategoryTypeIdentifier: Sendable { case sleepAnalysis }
public class HKObjectType: NSObject, @unchecked Sendable {
    let name: String
    init(name: String) { self.name = name }
    public class func workoutType() -> HKWorkoutType { HKWorkoutType(name: "workout") }
    public override func isEqual(_ object: Any?) -> Bool { (object as? HKObjectType)?.name == name }
    public override var hash: Int { name.hashValue }
}
public class HKSampleType: HKObjectType, @unchecked Sendable {}
public final class HKWorkoutType: HKSampleType, @unchecked Sendable {}
public final class HKSeriesType: HKSampleType, @unchecked Sendable {
    public class func workoutRoute() -> HKSeriesType { HKSeriesType(name: "route") }
}
public final class HKQuantityType: HKSampleType, @unchecked Sendable {
    public init(_ identifier: HKQuantityTypeIdentifier) { super.init(name: "\(identifier)") }
}
public final class HKCategoryType: HKSampleType, @unchecked Sendable {
    public init(_ identifier: HKCategoryTypeIdentifier) { super.init(name: "\(identifier)") }
}
public final class HKUnit: NSObject, Sendable {
    public class func count() -> HKUnit { HKUnit() }
    public class func minute() -> HKUnit { HKUnit() }
    public class func pound() -> HKUnit { HKUnit() }
    public class func inch() -> HKUnit { HKUnit() }
    public class func percent() -> HKUnit { HKUnit() }
    public class func meter() -> HKUnit { HKUnit() }
    public class func kilocalorie() -> HKUnit { HKUnit() }
    public class func secondUnit(with prefix: HKMetricPrefix) -> HKUnit { HKUnit() }
    public func unitDivided(by unit: HKUnit) -> HKUnit { HKUnit() }
}
public enum HKMetricPrefix: Int, Sendable { case none, milli, kilo }
public final class HKQuantity: NSObject, Sendable {
    public init(unit: HKUnit, doubleValue: Double) {}
    public func doubleValue(for unit: HKUnit) -> Double { 0 }
}
public final class HKSource: NSObject, Sendable {
    public let name = ""
    public let bundleIdentifier = ""
    public class func `default`() -> HKSource { HKSource() }
}
public final class HKSourceRevision: NSObject, Sendable { public let source = HKSource() }
public final class HKDevice: NSObject, Sendable { public class func local() -> HKDevice { HKDevice() } }
public class HKObject: NSObject, @unchecked Sendable {
    public let uuid = UUID()
    public var metadata: [String: Any]? { nil }
    public var sourceRevision: HKSourceRevision { HKSourceRevision() }
}
public class HKSample: HKObject, @unchecked Sendable {
    public let startDate = Date()
    public let endDate = Date()
}
public final class HKDeletedObject: NSObject, Sendable {}
public final class HKQueryAnchor: NSObject, Sendable {}
public final class HKQuantitySample: HKSample, @unchecked Sendable {
    public let quantity: HKQuantity
    public init(type: HKQuantityType, quantity: HKQuantity, start: Date, end: Date, metadata: [String: Any]? = nil) {
        self.quantity = quantity
    }
}
public final class HKCategorySample: HKSample, @unchecked Sendable { public let value = 0 }
public enum HKCategoryValueSleepAnalysis: Int, Sendable {
    case inBed, asleepUnspecified, awake, asleepCore, asleepDeep, asleepREM
    public static let allAsleepValues: Set<Self> = [.asleepUnspecified, .asleepCore, .asleepDeep, .asleepREM]
}
public final class HKStatistics: NSObject, Sendable {
    public let startDate = Date()
    public let endDate = Date()
    public func sumQuantity() -> HKQuantity? { nil }
    public func averageQuantity() -> HKQuantity? { nil }
    public func maximumQuantity() -> HKQuantity? { nil }
    public func minimumQuantity() -> HKQuantity? { nil }
    public func mostRecentQuantity() -> HKQuantity? { nil }
    public func mostRecentQuantityDateInterval() -> DateInterval? { nil }
}
public final class HKStatisticsCollection: NSObject, Sendable { public func statistics() -> [HKStatistics] { [] } }
public struct HKStatisticsOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let cumulativeSum = Self(rawValue: 16), discreteAverage = Self(rawValue: 2)
    public static let mostRecent = Self(rawValue: 32), discreteMin = Self(rawValue: 4), discreteMax = Self(rawValue: 8)
}
public struct HKError: Error {
    public enum Code: Int, Sendable {
        case errorHealthDataUnavailable, errorAuthorizationDenied, errorAuthorizationNotDetermined
        case errorDatabaseInaccessible, errorUserCanceled, errorNoData
    }
    public let code: Code
}
public enum HKAuthorizationStatus: Int, Sendable { case notDetermined, sharingDenied, sharingAuthorized }
public enum HKAuthorizationRequestStatus: Int, Sendable { case unknown, shouldRequest, unnecessary }
public enum HKUpdateFrequency: Int, Sendable { case immediate, hourly, daily, weekly }
