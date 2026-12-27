import CoreLocation

extension NSPredicate { static var nothing: NSPredicate { NSPredicate(value: false) } }
public class HKQuery: NSObject, @unchecked Sendable {
    public struct SampleOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let strictStartDate = Self(rawValue: 1), strictEndDate = Self(rawValue: 2)
    }
    public class func predicateForSamples(withStart start: Date?, end: Date?, options: SampleOptions = [])
        -> NSPredicate
    { .nothing }
    public class func predicateForObjects(from source: HKSource) -> NSPredicate { .nothing }
    public class func predicateForObjects(from workout: HKWorkout) -> NSPredicate { .nothing }
    public class func predicateForObjects(withMetadataKey key: String, allowedValues: [Any]) -> NSPredicate { .nothing }
    public class func predicateForObject(with uuid: UUID) -> NSPredicate { .nothing }
    public class func predicateForWorkouts(with type: HKWorkoutActivityType) -> NSPredicate { .nothing }
}
public typealias HKObserverQueryCompletionHandler = @Sendable () -> Void
public final class HKObserverQuery: HKQuery, @unchecked Sendable {
    public init(
        sampleType: HKSampleType, predicate: NSPredicate?,
        updateHandler:
            @escaping @Sendable (HKObserverQuery, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void
    ) {}
}
public final class HKAnchoredObjectQuery: HKQuery, @unchecked Sendable {
    public typealias Handler =
        @Sendable (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void
    public var updateHandler: Handler?
    public init(
        type: HKSampleType, predicate: NSPredicate?, anchor: HKQueryAnchor?, limit: Int,
        resultsHandler: @escaping Handler
    ) {}
}
public struct HKSamplePredicate<Sample: HKSample>: Sendable {}
extension HKSamplePredicate where Sample == HKQuantitySample {
    public static func quantitySample(type: HKQuantityType, predicate: NSPredicate? = nil) -> Self { Self() }
}
extension HKSamplePredicate where Sample == HKCategorySample {
    public static func categorySample(type: HKCategoryType, predicate: NSPredicate? = nil) -> Self { Self() }
}
extension HKSamplePredicate where Sample == HKWorkout {
    public static func workout(_ predicate: NSPredicate? = nil) -> Self { Self() }
}
extension HKSamplePredicate where Sample == HKSample {
    public static func sample(type: HKSampleType, predicate: NSPredicate? = nil) -> Self { Self() }
}
public struct HKSampleQueryDescriptor<Sample: HKSample>: Sendable {
    public init(predicates: [HKSamplePredicate<Sample>], sortDescriptors: [SortDescriptor<Sample>], limit: Int? = nil) {
    }
    public func result(for store: HKHealthStore) async throws -> [Sample] { [] }
}
public struct HKStatisticsQueryDescriptor: Sendable {
    public init(predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions) {}
    public func result(for store: HKHealthStore) async throws -> HKStatistics? { nil }
}
public struct HKStatisticsCollectionQueryDescriptor: Sendable {
    public init(
        predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, anchorDate: Date,
        intervalComponents: DateComponents
    ) {}
    public func result(for store: HKHealthStore) async throws -> HKStatisticsCollection { HKStatisticsCollection() }
}
public struct HKWorkoutRouteQueryDescriptor: Sendable {
    public init(_ route: HKWorkoutRoute) {}
    public func results(for store: HKHealthStore) -> AsyncThrowingStream<CLLocation, any Error> {
        AsyncThrowingStream { $0.finish() }
    }
}
public final class HKHealthStore: NSObject, @unchecked Sendable {
    public override init() {}
    public class func isHealthDataAvailable() -> Bool { false }
    public func authorizationStatus(for type: HKObjectType) -> HKAuthorizationStatus { .notDetermined }
    public func requestAuthorization(toShare share: Set<HKSampleType>, read: Set<HKObjectType>) async throws {}
    public func statusForAuthorizationRequest(
        toShare share: Set<HKSampleType>, read: Set<HKObjectType>
    ) async throws -> HKAuthorizationRequestStatus { .unknown }
    public func execute(_ query: HKQuery) {}
    public func stop(_ query: HKQuery) {}
    public func save(_ object: HKObject) async throws {}
    public func delete(_ object: HKObject) async throws {}
    @discardableResult public func deleteObjects(of type: HKObjectType, predicate: NSPredicate) async throws -> Int {
        0
    }
    public func enableBackgroundDelivery(
        for type: HKObjectType, frequency: HKUpdateFrequency,
        withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void
    ) {}
    public func startWatchApp(toHandle configuration: HKWorkoutConfiguration) async throws {}
    public func recoverActiveWorkoutSession() async throws -> HKWorkoutSession? { nil }
    @available(*, renamed: "recoverActiveWorkoutSession()")
    public func recoverActiveWorkoutSession(completion: @escaping @Sendable (HKWorkoutSession?, (any Error)?) -> Void) {
    }
}
