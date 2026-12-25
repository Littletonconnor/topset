import Contracts
import Foundation
import SwiftData
import Training

/// One finished run, walk or other cardio, as the Cardio page and its own page read it.
public struct RunSummary: Hashable, Sendable, Identifiable {
    /// Its workout's, and which exercise of it: one workout can hold a row and a ride.
    public var id: String { "\(workoutID):\(exerciseID)" }
    public var workoutID: String
    public var exerciseID: String
    public var name: String
    public var localDate: String
    public var startedAt: Date
    /// 0 when nothing measured a distance, as in a class.
    public var metres: Double
    /// Nil when only the distance was logged.
    public var seconds: Double?
    public var detail: RunDetailRecord?
    /// The app that recorded it, for a run from Apple Health.
    public var source: String?
    /// True when the lifter's AI logged it knowing only the day, so its start is made up.
    public var isTimeAssumed = false

    /// True when its start may be hours off: assumed, or typed in later.
    public var isLoose: Bool { isTimeAssumed || (source == nil && !hasReadings) }

    /// True with what only a recording leaves: a typed one has an average heart rate and an effort at most.
    private var hasReadings: Bool {
        guard let detail else { return false }
        return !detail.splits.isEmpty || detail.maxBpm != nil || detail.zoneSeconds != nil || detail.steps != nil
    }

    /// The run as the records math reads it.
    public var input: RunInput {
        RunInput(
            localDate: localDate, metres: metres, seconds: seconds,
            splits: (detail?.splits ?? []).map { RunSplit(metres: $0.meters, seconds: Double($0.seconds)) })
    }

    /// True for a walk or a hike.
    public var isWalk: Bool { RunExercises.isWalk(exerciseID) }

    public var family: CardioFamily { CardioExercises.family(exerciseID) ?? .other }

    /// A run, walk or hike, which has a mile time and records.
    public var isOnFoot: Bool { CardioExercises.isOnFoot(exerciseID) }

    /// How its distance reads: miles or km for a ride, metres for a rower.
    public var scale: DistanceUnit { RunFigure.scale(of: exerciseID) }

    /// How hard the lifter said it felt.
    public var effort: CardioEffort? { detail?.effort.flatMap(CardioEffort.init(rawValue:)) }

    public var avgBpm: Int? { detail?.avgBpm }
    public var maxBpm: Int? { detail?.maxBpm }

    /// Each split with its average heart rate, for a run's page.
    public var splits: [(split: RunSplit, bpm: Int?)] {
        (detail?.splits ?? []).map { (RunSplit(metres: $0.meters, seconds: Double($0.seconds)), $0.avgBpm) }
    }

    /// Seconds per mile or km over the whole run.
    public func pace(_ unit: RunUnit) -> Double? { RunRecords.pace(metres: metres, seconds: seconds, unit: unit) }
}

/// Reads every finished run, every finished walk, or all cardio, newest first.
public enum RunQuery {
    /// On a context of its own, off the main actor, so the running page draws at once and fills in.
    @concurrent
    public static func load(from container: ModelContainer, walks: Bool = false) async -> [RunSummary] {
        runs(in: ModelContext(container), walks: walks)
    }

    /// `since` leaves out the ones that started before it.
    public static func runs(
        in context: ModelContext, walks: Bool = false, since: Date = .distantPast
    ) -> [RunSummary] {
        fetch(RunExercises.ids(walks: walks), in: context, since: since)
    }

    /// All of it: runs, walks, rides, classes, machines and swims, on their own or inside a workout.
    public static func cardio(in context: ModelContext, since: Date = .distantPast) -> [RunSummary] {
        fetch(CardioExercises.ids, in: context, since: since)
    }

    /// The same on a context of its own, off the main actor.
    @concurrent
    public static func loadCardio(from container: ModelContainer) async -> [RunSummary] {
        cardio(in: ModelContext(container))
    }

    /// Every one of one kind, such as each row on the rower, off the main actor too.
    @concurrent
    public static func loadCardio(of exerciseID: String, from container: ModelContainer) async -> [RunSummary] {
        fetch([exerciseID], in: ModelContext(container), since: .distantPast)
    }

    private static func fetch(_ ids: [String], in context: ModelContext, since: Date) -> [RunSummary] {
        var descriptor = FetchDescriptor<WorkoutExercise>(
            predicate: #Predicate { row in
                ids.contains(row.exerciseID) && row.workout.flatMap { $0.startedAt >= since } == true
            })
        // Read together: one at a time is two more reads for every piece of cardio.
        descriptor.relationshipKeyPathsForPrefetching = [\.workout, \.sets]
        let rows = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return rows.compactMap(summary).sorted { $0.startedAt > $1.startedAt }
    }

    /// Whether the run that started at this moment is saved: one second of
    /// slack, since two can't start that close together.
    public static func hasRun(startedAt: Date, in context: ModelContext) -> Bool {
        cardio(in: context, since: startedAt.addingTimeInterval(-1))
            .contains { abs($0.startedAt.timeIntervalSince(startedAt)) < 1 }
    }

    /// One run, walk or other cardio by its workout's id.
    public static func run(_ workoutID: String, in context: ModelContext) -> RunSummary? {
        workout(workoutID, in: context)?
            .orderedExercises.first { CardioExercises.isCardio($0.exerciseID) }.flatMap(summary)
    }

    /// How hard the lifter said it was, as stored now.
    public static func effort(of run: RunSummary, in context: ModelContext) -> String? {
        workout(run.workoutID, in: context)?
            .orderedExercises.first { $0.exerciseID == run.exerciseID }?.run?.effort
    }

    private static func workout(_ id: String, in context: ModelContext) -> Workout? {
        var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    private static func summary(_ row: WorkoutExercise) -> RunSummary? {
        guard let workout = row.workout, workout.status == .completed else { return nil }
        let work = row.orderedSets.filter { $0.isLogged && $0.type.isWork }
        let metres = work.compactMap(\.distanceM).reduce(0, +)
        guard !work.isEmpty else { return nil }
        let timed = work.allSatisfy { $0.durationS != nil }
        let seconds = timed ? work.compactMap(\.durationS).reduce(0, +) : nil
        // On foot it is a distance; anything else can be time alone.
        guard metres > 0 || (!CardioExercises.isOnFoot(row.exerciseID) && (seconds ?? 0) > 0) else { return nil }
        return RunSummary(
            workoutID: workout.id, exerciseID: row.exerciseID, name: row.name, localDate: workout.localDate,
            startedAt: start(of: work, in: workout), metres: metres,
            seconds: seconds, detail: row.run,
            source: workout.healthSource.map(RunSources.title), isTimeAssumed: workout.isTimeAssumed)
    }

    /// When it began: the workout's own start when it was all of it, and inside
    /// a longer workout its first piece's end less its time.
    private static func start(of work: [WorkoutSet], in workout: Workout) -> Date {
        guard workout.exercises.count > 1, let first = work.first, let done = first.completedAt else {
            return workout.startedAt
        }
        return max(workout.startedAt, done.addingTimeInterval(-(first.durationS ?? 0)))
    }
}
