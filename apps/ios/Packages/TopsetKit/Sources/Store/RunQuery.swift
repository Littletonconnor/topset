import Contracts
import Foundation
import SwiftData
import Training

/// One finished run or walk, as the running page and a run's page read it.
public struct RunSummary: Hashable, Sendable, Identifiable {
    public var id: String { workoutID }
    public var workoutID: String
    public var exerciseID: String
    public var name: String
    public var localDate: String
    public var startedAt: Date
    public var metres: Double
    /// Nil when only the distance was logged.
    public var seconds: Double?
    public var detail: RunDetailRecord?
    /// The app that recorded it, for a run from Apple Health.
    public var source: String?

    /// The run as the records math reads it.
    public var input: RunInput {
        RunInput(
            localDate: localDate, metres: metres, seconds: seconds,
            splits: (detail?.splits ?? []).map { RunSplit(metres: $0.meters, seconds: Double($0.seconds)) })
    }

    /// True for a walk or a hike.
    public var isWalk: Bool { RunExercises.isWalk(exerciseID) }

    public var avgBpm: Int? { detail?.avgBpm }
    public var maxBpm: Int? { detail?.maxBpm }

    /// Each split with its average heart rate, for a run's page.
    public var splits: [(split: RunSplit, bpm: Int?)] {
        (detail?.splits ?? []).map { (RunSplit(metres: $0.meters, seconds: Double($0.seconds)), $0.avgBpm) }
    }

    /// Seconds per mile or km over the whole run.
    public func pace(_ unit: RunUnit) -> Double? { RunRecords.pace(metres: metres, seconds: seconds, unit: unit) }
}

/// Reads every finished run, or every finished walk, newest first.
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
        let ids = RunExercises.ids(walks: walks)
        let descriptor = FetchDescriptor<WorkoutExercise>(
            predicate: #Predicate { row in
                ids.contains(row.exerciseID) && row.workout.flatMap { $0.startedAt >= since } == true
            })
        let rows = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return rows.compactMap(summary).sorted { $0.startedAt > $1.startedAt }
    }

    /// Whether the run that started at this moment is saved: one second of
    /// slack, since two can't start that close together.
    public static func hasRun(startedAt: Date, in context: ModelContext) -> Bool {
        [false, true].contains { walks in
            runs(in: context, walks: walks, since: startedAt.addingTimeInterval(-1))
                .contains { abs($0.startedAt.timeIntervalSince(startedAt)) < 1 }
        }
    }

    /// One run or walk by its workout's id.
    public static func run(_ workoutID: String, in context: ModelContext) -> RunSummary? {
        var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == workoutID })
        descriptor.fetchLimit = 1
        guard let workout = Diagnostics.attempt({ try context.fetch(descriptor) })?.first else { return nil }
        return workout.orderedExercises.first {
            RunExercises.isRun($0.exerciseID) || RunExercises.isWalk($0.exerciseID)
        }.flatMap(summary)
    }

    private static func summary(_ row: WorkoutExercise) -> RunSummary? {
        guard let workout = row.workout, workout.status == .completed else { return nil }
        let work = row.orderedSets.filter { $0.isLogged && $0.type.isWork }
        let metres = work.compactMap(\.distanceM).reduce(0, +)
        guard !work.isEmpty, metres > 0 else { return nil }
        let timed = work.allSatisfy { $0.durationS != nil }
        return RunSummary(
            workoutID: workout.id, exerciseID: row.exerciseID, name: row.name, localDate: workout.localDate,
            startedAt: workout.startedAt, metres: metres,
            seconds: timed ? work.compactMap(\.durationS).reduce(0, +) : nil, detail: row.run,
            source: workout.healthSource)
    }
}
