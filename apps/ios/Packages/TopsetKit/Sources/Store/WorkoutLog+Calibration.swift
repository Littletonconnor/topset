import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Where Topset stands on this lift. A lift the catalog doesn't know
    /// can't be calibrated, so it counts as known and follows the plain
    /// rules: no RPE ask on its warm-ups, no larger first steps.
    public func calibrationState(of exercise: WorkoutExercise, nearFailure: Int? = nil) -> CalibrationState {
        calibration(of: exercise, nearFailure: nearFailure)?.state ?? .calibrated
    }

    /// The lifts in this workout Topset isn't sure of yet, whose last warm-up
    /// asks for RPE. Reads each lift's history, so screens call it when the
    /// workout opens or its lifts change, never on a tap.
    public func calibratingLifts(in workout: Workout) -> Set<String> {
        let nearFailure = nearFailureSessions()
        return Set(
            workout.exercises.filter { calibrationState(of: $0, nearFailure: nearFailure) != .calibrated }
                .map(\.exerciseID))
    }

    /// How sure Topset is of this lift's strength, from its sessions before
    /// this workout. Nil for an exercise the catalog doesn't know. Pass
    /// `nearFailure` when asking for several lifts, so it's read once.
    public func calibration(of exercise: WorkoutExercise, nearFailure: Int? = nil) -> Calibration? {
        guard let catalog = Catalog.exercise(exercise.exerciseID) else { return nil }
        let started = exercise.workout?.startedAt ?? .now
        let history = ExerciseStatsQuery.exposures(of: exercise.exerciseID, before: started, in: context).map {
            Exposure(localDate: $0.workout?.localDate ?? "", sets: $0.orderedSets.filter(\.isLogged).map(\.input))
        }
        let lifter = CalibrationLifter(
            experience: Profile(context: context).current()?.experience ?? .intermediate, sex: nil,
            bodyweightLb: BodyQuery.latestBodyweight(in: context) ?? Profile(context: context).current()?.bodyweightLb,
            nearFailureSessions: nearFailure ?? nearFailureSessions())
        let asOf = exercise.workout?.localDate ?? LocalDate.string(for: started)
        let input = CalibrationExercise(
            id: catalog.id, loadingType: catalog.loadingType, tracking: catalog.tracking, mechanic: catalog.mechanic,
            movementPattern: catalog.movementPattern ?? "")
        return Calibrate.calibrate(input, history: history, context: CalibrationContext(lifter: lifter, asOf: asOf))
    }

    /// Recent workouts with a set logged at RPE 9 or harder: how well the
    /// lifter knows what near failure feels like. Calibration stops counting
    /// at `nearFailureCap`, so only the latest sets are read.
    public func nearFailureSessions() -> Int {
        var descriptor = FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { $0.completedAt != nil && ($0.rpe ?? 0) >= 9 },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = Self.nearFailureScan
        let sets = (try? context.fetch(descriptor)) ?? []
        return min(Set(sets.compactMap { $0.exercise?.workout?.id }).count, Self.nearFailureCap)
    }

    /// Calibration's rir bias stops changing after this many sessions.
    static let nearFailureCap = 6
    /// Hard sets read to find them: ten a workout covers the cap.
    static let nearFailureScan = 60
}
