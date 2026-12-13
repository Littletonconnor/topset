import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// How sure Topset is of this lift's strength, from its sessions before
    /// this workout. Nil for an exercise the catalog doesn't know.
    public func calibration(of exercise: WorkoutExercise) -> Calibration? {
        guard let catalog = Catalog.exercise(exercise.exerciseID) else { return nil }
        let started = exercise.workout?.startedAt ?? .now
        let history = ExerciseStatsQuery.exposures(of: exercise.exerciseID, before: started, in: context).map {
            Exposure(localDate: $0.workout?.localDate ?? "", sets: $0.orderedSets.filter(\.isLogged).map(\.input))
        }
        let lifter = CalibrationLifter(
            experience: Profile(context: context).current()?.experience ?? .intermediate, sex: nil, bodyweightLb: nil,
            nearFailureSessions: nearFailureSessions())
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

/// Each lift's calibration state for the workout in progress, keyed by
/// workout and exercise, so logging a warm-up never fetches history.
@MainActor
enum CalibrationCache {
    static var states: [String: CalibrationState] = [:]

    static func key(_ exercise: WorkoutExercise) -> String {
        "\(exercise.workout?.id ?? "")|\(exercise.exerciseID)"
    }
}
