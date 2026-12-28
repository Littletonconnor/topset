import HealthKit

extension HKHealthStore {
    /// Whether the lifter lets Topset save `type`. HealthKit answers by asking another process and holds its caller
    /// until that replies, which on a phone just started can take minutes, so it is always asked off the main thread.
    @concurrent
    nonisolated func maySave(_ type: HKObjectType) async -> Bool {
        HKHealthStore.isHealthDataAvailable() && authorizationStatus(for: type) == .sharingAuthorized
    }
}
