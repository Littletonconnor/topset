import Foundation
import SwiftData
import Training

/// How strong the lifter is on every lift they have logged, worked out on this
/// phone so it is there offline and without friends.
public struct OwnStrength: Hashable, Sendable {
    public struct Lift: Hashable, Sendable, Identifiable {
        /// A catalog slug.
        public let id: String
        /// The day it was last logged, "2026-12-24".
        public let lastDay: String
        /// The set its level comes from.
        public var levelSet: LiftStrength.LevelSet?
        /// The same without today's workouts, to see that today moved the lifter up.
        public var before: LiftStrength.LevelSet?
        /// Percent stronger than 12 weeks ago.
        public var gain: Double?
        /// The best estimated max of the last 6 months, and the set it came from; older than that, the best ever.
        public var bestE1RMLb: Double?
        public var best: WorkSet?
        /// A set of the last workout that would earn a level, if only it had an RPE.
        public var ask: Unrated?

        public init(id: String, lastDay: String) {
            self.id = id
            self.lastDay = lastDay
        }
    }

    /// A set with no RPE.
    public struct Unrated: Hashable, Sendable {
        public let setID: String
        public let loadLb: Double
        public let reps: Int
        public let localDate: String

        public init(setID: String, loadLb: Double, reps: Int, localDate: String) {
            self.setID = setID
            self.loadLb = loadLb
            self.reps = reps
            self.localDate = localDate
        }
    }

    /// The last one logged first.
    public let lifts: [Lift]
    public let bodyweightLb: Double?

    public init(lifts: [Lift], bodyweightLb: Double?) {
        self.lifts = lifts
        self.bodyweightLb = bodyweightLb
    }

    /// Lifts whose sets are weight and reps, so there is a strength to compare.
    public static func compares(_ exercise: CatalogExercise) -> Bool {
        exercise.isLift && [.weightReps, .reps, .assistedReps].contains(exercise.tracking)
    }

    /// Reads it on a context of its own, off the main actor.
    @concurrent
    public static func load(from container: ModelContainer, now: Date = .now) async -> OwnStrength {
        read(in: ModelContext(container), now: now)
    }

    nonisolated static func read(in context: ModelContext, now: Date = .now) -> OwnStrength {
        let today = LocalDate.string(for: now)
        let bodyweight = BodyQuery.bodyweight(in: context)
        let start = now.addingTimeInterval(-Double(LiftStrength.levelDays + 1) * 86_400)
        let interval = DateInterval(start: start, end: .distantFuture)
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        // One read of every set, not one for each exercise of each workout.
        let sets = Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: interval)) } ?? []
        let logged = Dictionary(grouping: sets.filter(\.isLogged)) { $0.exercise?.persistentModelID }
        let pieces = workouts.map { workout in
            Piece(
                localDate: workout.localDate,
                lifts: workout.orderedExercises.map { ($0.exerciseID, logged[$0.persistentModelID] ?? []) })
        }
        let history = LiftHistory(
            pieces.reversed().map { $0.input(bodyweightLb: bodyweight) },
            catalog: ExerciseCatalog(
                indexing: Set(pieces.flatMap { $0.lifts.map(\.id) }).compactMap { Catalog.exercise($0)?.input }))
        let asks = Unrated.newest(in: pieces, today: today)
        let stats = Diagnostics.attempt { try context.fetch(ExerciseStatsQuery.recent(limit: 5_000)) } ?? []
        let lifts = stats.compactMap { stat -> Lift? in
            guard let exercise = Catalog.exercise(stat.exerciseID), compares(exercise) else { return nil }
            var lift = Lift(id: stat.exerciseID, lastDay: LocalDate.string(for: stat.lastPerformedAt))
            lift.read(history[stat.exerciseID], today: today)
            if lift.best == nil {
                lift.bestE1RMLb = stat.bestE1RMLb
                if let load = stat.bestSetLoadLb, let reps = stat.bestSetReps {
                    lift.best = WorkSet(loadLb: load, reps: reps, rpe: stat.bestSetRpe)
                }
            }
            if lift.levelSet == nil { lift.ask = asks[stat.exerciseID] }
            return lift
        }
        return OwnStrength(lifts: lifts, bodyweightLb: bodyweight)
    }
}

extension OwnStrength.Lift {
    /// Its figures from its days, oldest first.
    mutating func read(_ exposures: [LiftExposure], today: String) {
        let days = exposures.map(LiftStrength.Day.init)
        levelSet = LiftStrength.levelSet(days, today: today)
        before = LiftStrength.levelSet(days.filter { $0.localDate < today }, today: today)
        gain = LiftStrength.gainPercent(days, today: today)
        let top = exposures.max { ($0.e1rmLb ?? 0) < ($1.e1rmLb ?? 0) }
        bestE1RMLb = top?.e1rmLb
        best = top?.e1rmSet ?? exposures.last?.topSet
    }
}

extension OwnStrength.Unrated {
    /// How long after a workout the lifter still knows how hard it was, in days.
    static let remembered = 7

    /// Each lift's best set to rate: from its newest workout, when that was
    /// lately and none of its sets short enough for a level has an RPE.
    fileprivate static func newest(in pieces: [OwnStrength.Piece], today: String) -> [String: OwnStrength.Unrated] {
        var asks: [String: OwnStrength.Unrated] = [:]
        var seen: Set<String> = []
        for piece in pieces.prefix(while: { LocalDay.daysBetween($0.localDate, today) <= remembered }) {
            for (id, sets) in piece.lifts where seen.insert(id).inserted {
                let short = sets.filter {
                    $0.type.isWork && (1...LiftStrength.levelMaxReps).contains($0.reps ?? 0) && ($0.loadLb ?? 0) > 0
                }
                guard !short.contains(where: { $0.rpe != nil }),
                    let best = short.max(by: { estimate($0) < estimate($1) }), let load = best.loadLb,
                    let reps = best.reps
                else { continue }
                asks[id] = .init(setID: best.id, loadLb: load, reps: reps, localDate: piece.localDate)
            }
        }
        return asks
    }

    private static func estimate(_ set: WorkoutSet) -> Double {
        E1RM.epley(loadLb: set.loadLb ?? 0, reps: set.reps ?? 0, rir: 0)
    }
}

extension OwnStrength {
    /// One finished workout's logged sets by lift.
    fileprivate struct Piece {
        let localDate: String
        let lifts: [(id: String, sets: [WorkoutSet])]

        func input(bodyweightLb: Double?) -> SessionInput {
            SessionInput(
                localDate: localDate, bodyweightLb: bodyweightLb,
                exercises: lifts.map { SessionExerciseInput(exerciseId: $0.id, sets: $0.sets.map(\.input)) })
        }
    }
}
