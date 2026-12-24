import Contracts
import Foundation
import HealthKit
import Store
import Training

/// Runs, walks, rides, classes, machines and swims other apps saved to Apple
/// Health (Apple Watch's Workout app, Strava, Garmin, Peloton and the like),
/// with the distance, time, heart rate and climb the recording holds, and
/// per-mile or per-km splits for a run or a walk. Topset's own workouts in Health are skipped: the phone
/// already has them.
struct RunImport {
    let store: HKHealthStore
    /// What a split is long.
    let unit: RunUnit
    /// The lifter's heart rate zones.
    let zones: HeartZones

    /// Shorter than this, a class or ride was started by accident.
    private static let shortest = 60.0

    /// The kinds of Health workout that are cardio.
    static let types: [HKWorkoutActivityType] = [
        .running, .walking, .hiking, .cycling, .handCycling, .rowing, .elliptical, .stairClimbing, .stairs,
        .stepTraining, .swimming, .highIntensityIntervalTraining, .cardioDance, .socialDance, .mixedCardio,
        .boxing, .kickboxing, .jumpRope, .crossCountrySkiing,
    ]

    /// Every piece of cardio since `since` that isn't in `known`, newest
    /// first, so a band that saves every short walk never crowds out this week. A run or walk
    /// Health holds no distance for is left out.
    func runs(since: Date, now: Date, skipping known: Set<String>) async -> [RunEntry] {
        let cardio = NSCompoundPredicate(
            orPredicateWithSubpredicates: Self.types.map { HKQuery.predicateForWorkouts(with: $0) })
        let window = HKQuery.predicateForSamples(withStart: since, end: now)
        let topset = HKQuery.predicateForObjects(from: HKSource.default())
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            cardio, window, NSCompoundPredicate(notPredicateWithSubpredicate: topset),
        ])
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)],
            limit: 200)
        let workouts: [HKWorkout]
        do {
            workouts = try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.runs")
            return []
        }
        var entries: [RunEntry] = []
        for workout in workouts where !known.contains(workout.uuid.uuidString) {
            if let entry = await entry(for: workout) { entries.append(entry) }
        }
        return entries
    }

    private func entry(for workout: HKWorkout) async -> RunEntry? {
        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        let metres = await metres(of: workout)
        let place = Place(workout, metres: metres)
        let exerciseID = Self.exerciseID(workout.workoutActivityType, place: place)
        let onFoot = CardioExercises.isOnFoot(exerciseID)
        guard onFoot ? metres > 0 && workout.duration >= 1 : workout.duration >= Self.shortest else { return nil }
        let heart = workout.statistics(for: HKQuantityType(.heartRate))
        let climb = (workout.metadata?[HKMetadataKeyElevationAscended] as? HKQuantity)?.doubleValue(for: .meter())
        let beats = await beats(of: workout, bpm: bpmUnit)
        // A band can save its readings beside the workout, not in it, and Strava saves none.
        let read = LateHeart(beats: beats, seconds: workout.duration, splits: [])
        let splits = onFoot ? await splits(of: workout, beats: beats) : []
        let detail = RunDetailRecord(
            avgBpm: heart?.averageQuantity().map { Int($0.doubleValue(for: bpmUnit).rounded()) } ?? read?.avgBpm,
            maxBpm: heart?.maximumQuantity().map { Int($0.doubleValue(for: bpmUnit).rounded()) } ?? read?.maxBpm,
            elevationGainM: climb, zoneSeconds: zones.seconds(beats, through: workout.duration), splits: splits)
        return RunEntry(
            exerciseID: exerciseID, startedAt: workout.startDate, metres: metres, seconds: workout.duration,
            detail: detail, health: (workout.uuid.uuidString, workout.sourceRevision.source.name))
    }

    /// The distance the workout holds, or else what its own app saved to
    /// Health while it ran. 0 when nothing measured one.
    private func metres(of workout: HKWorkout) async -> Double {
        guard let type = Self.distanceType(workout.workoutActivityType) else { return 0 }
        if let held = workout.statistics(for: type)?.sumQuantity() { return held.doubleValue(for: .meter()) }
        let during = HKQuery.predicateForSamples(
            withStart: workout.startDate, end: workout.endDate, options: [.strictStartDate])
        let own = HKQuery.predicateForObjects(from: workout.sourceRevision.source)
        let query = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(
                type: type, predicate: NSCompoundPredicate(andPredicateWithSubpredicates: [during, own])),
            options: .cumulativeSum)
        do {
            return try await query.result(for: store)?.sumQuantity()?.doubleValue(for: .meter()) ?? 0
        } catch {
            // Health answers "no data" with an error too, as for a class with no distance.
            if (error as? HKError)?.code != .errorNoData { Diagnostics.report(error, area: "health.distance") }
            return 0
        }
    }

    /// Where Health keeps the distance of a kind of workout; nil for a class.
    private static func distanceType(_ type: HKWorkoutActivityType) -> HKQuantityType? {
        switch type {
        case .running, .walking, .hiking: HKQuantityType(.distanceWalkingRunning)
        case .cycling: HKQuantityType(.distanceCycling)
        case .rowing: HKQuantityType(.distanceRowing)
        case .swimming: HKQuantityType(.distanceSwimming)
        case .crossCountrySkiing: HKQuantityType(.distanceCrossCountrySkiing)
        default: nil
        }
    }

    /// Every heart rate reading during the workout, from its start.
    private func beats(of workout: HKWorkout, bpm: HKUnit) async -> [RunSplitter.Beat] {
        let start = workout.startDate
        let during = HKQuery.predicateForSamples(withStart: start, end: workout.endDate)
        let heart = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.heartRate), predicate: during)],
            sortDescriptors: [SortDescriptor(\.startDate)])
        return await readings(heart).map {
            RunSplitter.Beat(at: $0.startDate.timeIntervalSince(start), bpm: $0.quantity.doubleValue(for: bpm))
        }
    }

    /// Per-mile or per-km splits from the run's own distance samples, with the
    /// heart rate read during each. Empty when the recording has no samples.
    private func splits(
        of workout: HKWorkout, beats: [RunSplitter.Beat]
    ) async -> [RunDetailRecord.Split] {
        let start = workout.startDate
        let distance = HKSampleQueryDescriptor(
            predicates: [
                .quantitySample(
                    type: HKQuantityType(.distanceWalkingRunning), predicate: HKQuery.predicateForObjects(from: workout)
                )
            ],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let samples = await readings(distance).map {
            RunSplitter.Distance(
                start: $0.startDate.timeIntervalSince(start), end: $0.endDate.timeIntervalSince(start),
                metres: $0.quantity.doubleValue(for: .meter()))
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
