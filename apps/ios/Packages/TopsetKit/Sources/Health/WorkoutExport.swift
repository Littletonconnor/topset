import Foundation
import HealthKit
import Store

/// Writes a finished Topset workout to Apple Health as a traditional strength
/// training workout, tagged with Topset's id so Health shows where it came from.
struct WorkoutExport {
    let store: HKHealthStore

    /// The new Health workout's id, or nil when Health refused it (no write
    /// access, or the store is locked).
    func write(name: String, id: String, start: Date, end: Date) async -> UUID? {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: start)
            try await builder.addMetadata([HKMetadataKeyExternalUUID: id, HKMetadataKeyWorkoutBrandName: name])
            try await builder.endCollection(at: max(end, start.addingTimeInterval(60)))
            return try await builder.finishWorkout()?.uuid
        } catch {
            builder.discardWorkout()
            return nil
        }
    }
}
