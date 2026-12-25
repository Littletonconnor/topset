import Foundation
import HealthKit
import Store

/// Writes a finished Topset workout to Apple Health as a traditional strength
/// training workout, and each cardio exercise in it as a workout of its own
/// type with its distance, tagged with Topset's ids so Health shows where
/// they came from.
struct WorkoutExport {
    let store: HKHealthStore

    /// The Health workout's id, or nil when Health refused it (no write
    /// access, or the store is locked). A workout Topset already wrote, such
    /// as one saved just before the app was closed, is found, not written again.
    func write(name: String, id: String, start: Date, end: Date) async -> UUID? {
        await write(
            tag: (name, id), type: .traditionalStrengthTraining,
            span: (start, max(end, start.addingTimeInterval(60))),
            distance: nil)
    }

    /// A cardio exercise as its own Health workout; one it already has is
    /// found, not written again.
    @discardableResult
    func write(_ cardio: CardioSession) async -> UUID? {
        let distance = cardio.metres.flatMap { metres in
            Self.distanceType(cardio.kind).map { (type: $0, metres: metres) }
        }
        return await write(
            tag: (cardio.name, cardio.externalID), type: Self.activityType(cardio.kind),
            span: (cardio.start, cardio.end), distance: distance)
    }

    /// `tag`: the name Health shows and the Topset id that finds it again.
    private func write(
        tag: (name: String, id: String), type: HKWorkoutActivityType, span: (start: Date, end: Date),
        distance: (type: HKQuantityType, metres: Double)?
    ) async -> UUID? {
        do {
            if let existing = try await written(id: tag.id) { return existing }
        } catch {
            // Unread isn't unwritten: writing now could save it twice, so the next refresh looks again.
            Diagnostics.report(error, area: "health.written")
            return nil
        }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = type
        configuration.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: span.start)
            try await builder.addMetadata([HKMetadataKeyExternalUUID: tag.id, HKMetadataKeyWorkoutBrandName: tag.name])
            if let distance, store.authorizationStatus(for: distance.type) == .sharingAuthorized {
                let quantity = HKQuantity(unit: .meter(), doubleValue: distance.metres)
                try await builder.addSamples([
                    HKQuantitySample(type: distance.type, quantity: quantity, start: span.start, end: span.end)
                ])
            }
            try await builder.endCollection(at: span.end)
            return try await builder.finishWorkout()?.uuid
        } catch {
            Diagnostics.report(error, area: "health.export-workout")
            builder.discardWorkout()
            return nil
        }
    }

    /// Takes back a workout Topset wrote, by its id in Health, with the
    /// distance in it. Another app's workout is never touched.
    func remove(id: String) async {
        guard let uuid = UUID(uuidString: id) else { return }
        let mine = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObject(with: uuid), HKQuery.predicateForObjects(from: HKSource.default()),
        ])
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(mine)], sortDescriptors: [SortDescriptor(\.startDate)], limit: 1)
        do {
            guard let workout = try await query.result(for: store).first else { return }
            for (type, _) in workout.allStatistics where store.authorizationStatus(for: type) == .sharingAuthorized {
                _ = try await store.deleteObjects(of: type, predicate: HKQuery.predicateForObjects(from: workout))
            }
            try await store.delete(workout)
        } catch {
            Diagnostics.report(error, area: "health.remove-workout")
        }
    }

    /// A workout this app wrote earlier for the Topset workout `id`. HealthKit
    /// always lets an app read the samples it saved itself.
    private func written(id: String) async throws -> UUID? {
        let tagged = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID, allowedValues: [id])
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(tagged)], sortDescriptors: [SortDescriptor(\.startDate)], limit: 1)
        return try await query.result(for: store).first?.uuid
    }
}
