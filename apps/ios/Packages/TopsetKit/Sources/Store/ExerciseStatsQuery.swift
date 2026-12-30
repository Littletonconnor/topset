import Foundation
import SwiftData
import Training

/// Reads of the per-exercise figures computed when workouts finish.
public enum ExerciseStatsQuery {
    public static func stats(for exerciseID: String, in context: ModelContext) -> ExerciseStats? {
        var descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Each exercise's stats by id, in one fetch; exercises never logged are left out.
    static func stats(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: ExerciseStats] {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return Dictionary(stats.map { ($0.exerciseID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The next load each exercise's own history gives, in one fetch: what
    /// a workout pre-fills before a plan's load. Exercises never logged, or
    /// with no load yet, are left out.
    public static func nextLoads(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: Double] {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return Dictionary(
            stats.compactMap { stat in stat.nextLoadLb.map { (stat.exerciseID, $0) } },
            uniquingKeysWith: { first, _ in first })
    }

    /// Each exercise's best est. 1RM before today, in one fetch, read when a
    /// workout opens so logging a set never waits on a fetch. Exercises with
    /// no best yet are left out.
    public static func bestE1RMs(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: Double] {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return Dictionary(
            stats.compactMap { stat in stat.bestE1RMLb.map { (stat.exerciseID, $0) } },
            uniquingKeysWith: { first, _ in first })
    }

    /// What progression last decided for a lift, and the line it gave.
    public struct Decided: Hashable, Sendable {
        public var because: String
        public var decision: NextTargetResult.Decision
        /// The lift's first sets go heavier than the rest.
        public var oneSetAtATime: Bool
        /// Last time's working sets.
        public var lastSets: [SetInput]
        /// The load the lift's own history gives next.
        public var nextLoadLb: Double?
    }

    /// Each exercise's last progression decision, in one fetch, read when a
    /// workout opens so Why this weight can say which rule set the load.
    public static func decisions(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: Decided] {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return Dictionary(
            stats.map { stat in
                let first = stat.nextClimb.firstSets != nil
                return (
                    stat.exerciseID,
                    Decided(
                        because: stat.because, decision: stat.decision, oneSetAtATime: first, lastSets: stat.lastSets,
                        nextLoadLb: stat.nextLoadLb)
                )
            },
            uniquingKeysWith: { first, _ in first })
    }

    /// The lifts in `exerciseIDs` last done more than 4 weeks before `date`,
    /// whose first load back starts lighter.
    public static func backFromBreak(_ exerciseIDs: Set<String>, on date: Date, in context: ModelContext) -> Set<String>
    {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let today = LocalDate.string(for: date)
        let back = (Diagnostics.attempt { try context.fetch(descriptor) } ?? []).filter {
            SessionStart.isBack(last: LocalDate.string(for: $0.lastPerformedAt), today: today)
        }
        return Set(back.map(\.exerciseID))
    }

    /// The exercises logged most recently, for the picker's Recent section.
    public static func recent(limit: Int = 8) -> FetchDescriptor<ExerciseStats> {
        let cardio = CardioExercises.ids
        var descriptor = FetchDescriptor<ExerciseStats>(
            predicate: #Predicate { !cardio.contains($0.exerciseID) },
            // Lifts of one workout share its time, so their names settle the order.
            sortBy: [SortDescriptor(\.lastPerformedAt, order: .reverse), SortDescriptor(\.name)])
        descriptor.fetchLimit = limit
        return descriptor
    }

    /// Sessions of a lift calibration reads in a workout: enough that a lift
    /// logged for months reads as known even with no RPE rated (an unrated
    /// set counts for less), few enough to open a workout quickly.
    static let recentSessions = 12

    /// Logged working sets of an exercise in earlier finished workouts, newest
    /// first: the history the progression rule judges. A HIIT workout's are left out: they are light and
    /// against the clock, so they say nothing about the weight to lift next.
    static func exposures(
        of exerciseID: String, before date: Date, in context: ModelContext, limit: Int = recentSessions
    )
        -> [WorkoutExercise]
    {
        // Filtered, sorted and cut in the store, so years of history read
        // only the rows asked for. The fetch is of workouts, sorted by their
        // own start: while a new workout is still unsaved (starting a program
        // day fills its warm-ups before saving), SwiftData sorts in memory
        // and stops the app on a sort through `\.workout?.startedAt`.
        let completed = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate<Workout> { workout in
                workout.statusRaw == completed && workout.startedAt < date
                    && workout.exercises.contains { $0.exerciseID == exerciseID && $0.circuitRestSeconds == nil }
            },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        if limit < Int.max { descriptor.fetchLimit = limit }
        let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        guard let oldest = workouts.last?.startedAt else { return [] }
        // Their lift and its sets in two more reads: walking each workout's
        // exercises and each exercise's sets reads the store once for each.
        var lift = FetchDescriptor<WorkoutExercise>(
            predicate: #Predicate<WorkoutExercise> { entry in
                entry.exerciseID == exerciseID && entry.circuitRestSeconds == nil
                    && entry.workout.flatMap { $0.startedAt >= oldest && $0.startedAt < date } == true
            },
            sortBy: [SortDescriptor(\.position)])
        lift.relationshipKeyPathsForPrefetching = [\.sets]
        let entries = Diagnostics.attempt { try context.fetch(lift) } ?? []
        let byWorkout = Dictionary(grouping: entries) { $0.workout?.persistentModelID }
        return Array(workouts.flatMap { byWorkout[$0.persistentModelID] ?? [] }.prefix(limit))
    }
}

extension WorkoutExercise {
    /// Its logged sets as the progression rule and calibration read them,
    /// on its workout's day, marked when that workout was a deload.
    var exposure: Exposure {
        Exposure(
            localDate: workout?.localDate ?? "", sets: orderedSets.filter(\.isLogged).counted,
            deload: workout?.deload ?? false)
    }
}
