import Foundation
import HealthKit
import Store

/// Writes a finished Topset workout to Apple Health as a traditional strength
/// training workout, tagged with Topset's id so Health shows where it came from.
struct WorkoutExport {
    let store: HKHealthStore

    /// The Health workout's id, or nil when Health refused it (no write
    /// access, or the store is locked). A workout Topset already wrote, such
    /// as one saved just before the app was closed, is found, not written again.
    func write(name: String, id: String, start: Date, end: Date) async -> UUID? {
        if let existing = await written(id: id) { return existing }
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
            Diagnostics.report(error, area: "health.export-workout")
            builder.discardWorkout()
            return nil
        }
    }

    /// A workout this app wrote earlier for the Topset workout `id`. HealthKit
    /// always lets an app read the samples it saved itself.
    private func written(id: String) async -> UUID? {
        let tagged = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID, allowedValues: [id])
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(tagged)], sortDescriptors: [SortDescriptor(\.startDate)], limit: 1)
        return try? await query.result(for: store).first?.uuid
    }
}
