import Contracts
import Foundation
import HealthKit
import Store
import Training

/// Runs, walks and hikes other apps saved to Apple Health (Apple Watch's
/// Workout app, Strava, Garmin, Nike Run Club and the like), with the
/// distance, time, heart rate, climb and per-mile or per-km splits the
/// recording holds. Topset's own workouts in Health are skipped: the phone
/// already has them.
struct RunImport {
    let store: HKHealthStore

    /// Every run, walk and hike since `since` that isn't in `known`, oldest
    /// first, with splits per `unit`. One Health holds no distance for is left out.
    func runs(since: Date, now: Date, skipping known: Set<String>, unit: RunUnit) async -> [RunEntry] {
        let onFoot = NSCompoundPredicate(
            orPredicateWithSubpredicates: [.running, .walking, .hiking].map { HKQuery.predicateForWorkouts(with: $0) })
        let window = HKQuery.predicateForSamples(withStart: since, end: now)
        let topset = HKQuery.predicateForObjects(from: HKSource.default())
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            onFoot, window, NSCompoundPredicate(notPredicateWithSubpredicate: topset),
        ])
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\.startDate)], limit: 200)
        let workouts: [HKWorkout]
        do {
            workouts = try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.runs")
            return []
        }
        var entries: [RunEntry] = []
        for workout in workouts where !known.contains(workout.uuid.uuidString) {
            if let entry = await entry(for: workout, unit: unit) { entries.append(entry) }
        }
        return entries
    }

    private func entry(for workout: HKWorkout, unit: RunUnit) async -> RunEntry? {
        let distanceType = HKQuantityType(.distanceWalkingRunning)
        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        guard let metres = workout.statistics(for: distanceType)?.sumQuantity()?.doubleValue(for: .meter()),
            metres > 0, workout.duration >= 1
        else { return nil }
        let heart = workout.statistics(for: HKQuantityType(.heartRate))
        let indoor = workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool ?? false
        let climb = (workout.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity)?.doubleValue(for: .meter())
        let splits = await splits(of: workout, unit: unit, bpm: bpmUnit)
        let detail = RunDetailRecord(
            avgBpm: heart?.averageQuantity().map { Int($0.doubleValue(for: bpmUnit).rounded()) },
            maxBpm: heart?.maximumQuantity().map { Int($0.doubleValue(for: bpmUnit).rounded()) },
            elevationGainM: climb, splits: splits)
        return RunEntry(
            exerciseID: Self.exerciseID(workout.workoutActivityType, indoor: indoor), startedAt: workout.startDate,
            metres: metres, seconds: workout.duration, detail: detail,
            health: (workout.uuid.uuidString, workout.sourceRevision.source.name))
    }

    /// The catalog exercise a Health workout is saved as.
    static func exerciseID(_ type: HKWorkoutActivityType, indoor: Bool) -> String {
        switch type {
        case .walking: indoor ? RunExercises.treadmillWalk : RunExercises.walk
        case .hiking: RunExercises.hike
        default: indoor ? RunExercises.treadmill : RunExercises.outdoor
        }
    }

    /// Per-mile or per-km splits from the run's own distance samples, with the
    /// heart rate read during each. Empty when the recording has no samples.
    private func splits(of workout: HKWorkout, unit: RunUnit, bpm: HKUnit) async -> [RunDetailRecord.Split] {
        let start = workout.startDate
        let during = HKQuery.predicateForSamples(withStart: start, end: workout.endDate)
        let distance = HKSampleQueryDescriptor(
            predicates: [
                .quantitySample(
                    type: HKQuantityType(.distanceWalkingRunning), predicate: HKQuery.predicateForObjects(from: workout)
                )
            ],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let heart = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.heartRate), predicate: during)],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let samples = await readings(distance).map {
            RunSplitter.Distance(
                start: $0.startDate.timeIntervalSince(start), end: $0.endDate.timeIntervalSince(start),
                metres: $0.quantity.doubleValue(for: .meter()))
        }
        let beats = await readings(heart).map {
            RunSplitter.Beat(at: $0.startDate.timeIntervalSince(start), bpm: $0.quantity.doubleValue(for: bpm))
        }
        return RunSplitter.splits(samples, beats: beats, unitMetres: unit.metres).map {
            RunDetailRecord.Split(meters: $0.metres, seconds: Int($0.seconds), avgBpm: $0.avgBpm)
        }
    }

    /// The readings `query` finds. None when Health refuses: the run still comes in, without its splits.
    private func readings(_ query: HKSampleQueryDescriptor<HKQuantitySample>) async -> [HKQuantitySample] {
        do {
            return try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.splits")
            return []
        }
    }
}
