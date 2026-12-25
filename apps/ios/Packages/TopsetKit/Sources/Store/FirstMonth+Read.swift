import Foundation
import SwiftData
import Training

/// The first month, read from the phone's log for a lifter in their first year.
extension FirstMonth {
    /// Its name among the recaps opened, kept under `RecapOffer.openedKey`.
    public static let openedKey = "first-month"

    /// Workouts read to find the first lifting ones: a month of lifting with a run every day fits.
    private static let mostRead = 120

    /// The days it covers; nil before its eighth workout, and for a lifter
    /// who came with years behind them.
    public static func span(in context: ModelContext) -> Span? {
        Span(liftingWorkouts(in: context).map(\.localDate))
    }

    /// The page as of now; nil until the eighth workout.
    public static func read(_ context: ModelContext) -> FirstMonth? {
        let workouts = liftingWorkouts(in: context)
        let workoutDays = workouts.map(\.localDate)
        guard let span = Span(workoutDays) else { return nil }
        let inside = workouts.filter { $0.localDate <= span.through }
        let logged = loggedDays(of: inside)
        let athlete = Self.athlete(in: context)
        let lifter = CalibrationLifter(
            experience: athlete?.experience ?? .new, sex: athlete?.sexRaw,
            bodyweightLb: BodyQuery.latestBodyweight(in: context) ?? athlete?.bodyweightLb, nearFailureSessions: 0,
            ratingOffset: nil)
        let lifts = logged.compactMap { id, days -> Lift? in
            guard let exercise = WorkoutLog.calibrationInput(id) else { return nil }
            return lift(exercise, days: days) { index in
                hasFound(id, on: days[index].localDate, logged: logged, lifter: lifter)
            }
        }
        return FirstMonth(span: span, workoutDays: workoutDays, lifts: lifts)
    }

    /// Whether Topset had found a lift's weight by the end of a day, from
    /// what was logged up to it.
    private static func hasFound(
        _ id: String, on day: String, logged: [String: [Day]], lifter: CalibrationLifter
    ) -> Bool {
        let histories = WorkoutLog.calibrationChain(id).reduce(into: [String: [Exposure]]()) { histories, lift in
            histories[lift] = (logged[lift] ?? []).filter { $0.localDate <= day }.reversed().map {
                Exposure(localDate: $0.localDate, sets: $0.sets, deload: false)
            }
        }
        let calibration = Calibrate.many(
            [id], context: CalibrationContext(lifter: lifter, asOf: day), histories: histories,
            exercise: WorkoutLog.calibrationInput
        )[id]
        return calibration.map { $0.state != .finding } ?? false
    }

    /// Each lift's logged sets by day, oldest first.
    private static func loggedDays(of workouts: [Workout]) -> [String: [Day]] {
        var lifts: [String: [Day]] = [:]
        for workout in workouts {
            for exercise in workout.orderedExercises where !CardioExercises.isCardio(exercise.exerciseID) {
                let sets = exercise.orderedSets.filter(\.isLogged).map(\.input)
                guard !sets.isEmpty else { continue }
                lifts[exercise.exerciseID, default: []].append(Day(localDate: workout.localDate, sets: sets))
            }
        }
        return lifts
    }

    /// The first finished workouts with a lift in them, oldest first; none for a lifter past their first year.
    private static func liftingWorkouts(in context: ModelContext) -> [Workout] {
        guard athlete(in: context)?.experience == .new else { return [] }
        var descriptor = WorkoutQuery.completed()
        descriptor.sortBy = [SortDescriptor(\.startedAt)]
        descriptor.fetchLimit = mostRead
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return workouts.filter { workout in
            workout.exercises.contains { !CardioExercises.isCardio($0.exerciseID) }
        }
    }

    private static func athlete(in context: ModelContext) -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The page, worked out off the main actor on a context of its own.
    @concurrent
    public static func load(from container: ModelContainer) async -> FirstMonth? {
        read(ModelContext(container))
    }
}
