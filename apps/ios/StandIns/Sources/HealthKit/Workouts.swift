public enum HKWorkoutActivityType: UInt, Sendable {
    case running, walking, hiking, cycling, rowing, swimming, elliptical, stairClimbing, crossCountrySkiing, mixedCardio
    case traditionalStrengthTraining, functionalStrengthTraining, highIntensityIntervalTraining, yoga, pilates, barre
    case cardioDance, kickboxing, boxing, jumpRope, stairs, stepTraining, coreTraining, flexibility, soccer, basketball
    case tennis, handCycling, other, downhillSkiing, skatingSports, dance, mindAndBody, socialDance
}
public enum HKWorkoutSwimmingLocationType: Int, Sendable { case unknown, pool, openWater }
public enum HKWorkoutSessionLocationType: Int, Sendable {
    case unknown = 1
    case indoor, outdoor
}
public final class HKWorkoutConfiguration: NSObject, @unchecked Sendable {
    public var activityType = HKWorkoutActivityType.other
    public var locationType = HKWorkoutSessionLocationType.unknown
    public var swimmingLocationType = HKWorkoutSwimmingLocationType.unknown
    public var lapLength: HKQuantity?
}
public final class HKWorkout: HKSample, @unchecked Sendable {
    public var workoutActivityType: HKWorkoutActivityType { .other }
    public var duration: TimeInterval { 0 }
    public var allStatistics: [HKQuantityType: HKStatistics] { [:] }
    public func statistics(for type: HKQuantityType) -> HKStatistics? { nil }
}
public final class HKWorkoutRoute: HKSample, @unchecked Sendable {}
public class HKWorkoutBuilder: NSObject, @unchecked Sendable {
    override init() {}
    public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration, device: HKDevice?) {}
    public func beginCollection(at start: Date) async throws {}
    public func endCollection(at end: Date) async throws {}
    public func addMetadata(_ metadata: [String: Any]) async throws {}
    public func addSamples(_ samples: [HKSample]) async throws {}
    @discardableResult public func finishWorkout() async throws -> HKWorkout? { nil }
    public func discardWorkout() {}
    public func statistics(for type: HKQuantityType) -> HKStatistics? { nil }
}
public final class HKLiveWorkoutDataSource: NSObject {
    public init(healthStore: HKHealthStore, workoutConfiguration: HKWorkoutConfiguration?) {}
}
public protocol HKLiveWorkoutBuilderDelegate: NSObjectProtocol {
    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>)
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder)
}
public final class HKLiveWorkoutBuilder: HKWorkoutBuilder, @unchecked Sendable {
    public weak var delegate: (any HKLiveWorkoutBuilderDelegate)?
    public var dataSource: HKLiveWorkoutDataSource?
    public var startDate: Date? { nil }
}
public final class HKWorkoutSession: NSObject, @unchecked Sendable {
    public enum State: Int, Sendable { case notStarted, running, ended, paused, prepared, stopped }
    public let workoutConfiguration = HKWorkoutConfiguration()
    public var state: State { .notStarted }
    public var startDate: Date? { nil }
    override init() {}
    public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration) throws {}
    public func associatedWorkoutBuilder() -> HKLiveWorkoutBuilder { HKLiveWorkoutBuilder() }
    public func startActivity(with date: Date?) {}
    public func stopActivity(with date: Date?) {}
    public func pause() {}
    public func resume() {}
    public func end() {}
}
