import Foundation
import SwiftData
import Training

/// How strong the lifter is on one lift, worked out on this phone so it is
/// there offline and without friends.
public struct OwnStrength: Hashable, Sendable {
    public struct Lift: Hashable, Sendable, Identifiable {
        /// A catalog slug.
        public let id: String
        /// The set its level comes from.
        public var levelSet: LiftStrength.LevelSet?
        /// The same without today's workouts, to see that today moved the lifter up.
        public var before: LiftStrength.LevelSet?
        /// Percent stronger than 12 weeks ago.
        public var gain: Double?
        /// The same in pounds.
        public var gainLb: Double?
        /// The best estimated max of the last 6 months, and the set it came from; older than that, the best ever.
        public var bestE1RMLb: Double?
        public var best: WorkSet?
        /// A set of the last workout that would earn a level, if only it had an RPE.
        public var ask: Unrated?

        public init(id: String) { self.id = id }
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

    /// Nil until the lift is logged.
    public let lift: Lift?
    public let bodyweightLb: Double?

    public init(lift: Lift?, bodyweightLb: Double?) {
        self.lift = lift
        self.bodyweightLb = bodyweightLb
    }

    /// Reads it on a context of its own, off the main actor.
    @concurrent
    public static func load(
        _ exerciseID: String, from container: ModelContainer, now: Date = .now
    ) async -> OwnStrength {
        read(exerciseID, in: ModelContext(container), now: now)
    }

    nonisolated static func read(_ exerciseID: String, in context: ModelContext, now: Date = .now) -> OwnStrength {
        let bodyweight = BodyQuery.bodyweight(in: context)
        guard let exercise = Catalog.exercise(exerciseID),
            let stat = ExerciseStatsQuery.stats(for: exerciseID, in: context)
        else { return OwnStrength(lift: nil, bodyweightLb: bodyweight) }
        let today = LocalDate.string(for: now)
        let days = days(
            of: exerciseID, since: now.addingTimeInterval(-Double(LiftStrength.levelDays + 1) * 86_400), in: context)
        let history = LiftHistory(
            days.map { day in
                SessionInput(
                    localDate: day.localDate, bodyweightLb: bodyweight,
                    exercises: [SessionExerciseInput(exerciseId: exerciseID, sets: day.sets.counted)])
            },
            catalog: ExerciseCatalog(indexing: [exercise.input]))
        var lift = Lift(id: exerciseID)
        lift.read(history[exerciseID], today: today)
        if lift.best == nil {
            lift.bestE1RMLb = stat.bestE1RMLb
            if let load = stat.bestSetLoadLb, let reps = stat.bestSetReps {
                lift.best = WorkSet(loadLb: load, reps: reps, rpe: stat.bestSetRpe)
            }
        }
        if lift.levelSet == nil { lift.ask = days.last.flatMap { Unrated($0, today: today) } }
        return OwnStrength(lift: lift, bodyweightLb: bodyweight)
    }

    /// The lift's logged sets in each finished workout since a day, oldest first.
    private static func days(of exerciseID: String, since start: Date, in context: ModelContext) -> [Day] {
        let descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        let entries = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return entries.compactMap { entry -> (start: Date, day: Day)? in
            guard let workout = entry.workout, workout.status == .completed, workout.startedAt >= start else {
                return nil
            }
            let sets = entry.orderedSets.filter(\.isLogged)
            return sets.isEmpty ? nil : (workout.startedAt, Day(localDate: workout.localDate, sets: sets))
        }
        .sorted { $0.start < $1.start }
        .map(\.day)
    }

    fileprivate struct Day {
        let localDate: String
        let sets: [WorkoutSet]
    }
}

extension OwnStrength.Lift {
    /// Its figures from its days, oldest first.
    mutating func read(_ exposures: [LiftExposure], today: String) {
        let days = exposures.map(LiftStrength.Day.init)
        levelSet = LiftStrength.levelSet(days, today: today)
        before = LiftStrength.levelSet(days.filter { $0.localDate < today }, today: today)
        gain = LiftStrength.gainPercent(days, today: today)
        gainLb = LiftStrength.gainPounds(days, today: today)
        let top = exposures.max { ($0.e1rmLb ?? 0) < ($1.e1rmLb ?? 0) }
        bestE1RMLb = top?.e1rmLb
        best = top?.e1rmSet ?? exposures.last?.topSet
    }
}

extension OwnStrength.Unrated {
    /// How long after a workout the lifter still knows how hard it was, in days.
    static let remembered = 7

    /// The best set of the newest workout, when that was lately and none of
    /// its sets short enough for a level has an RPE.
    fileprivate init?(_ day: OwnStrength.Day, today: String) {
        let short = day.sets.filter {
            $0.type.isWork && (1...LiftStrength.levelMaxReps).contains($0.reps ?? 0) && ($0.loadLb ?? 0) > 0
                && !$0.loadInDoubt
        }
        guard LocalDay.daysBetween(day.localDate, today) <= Self.remembered, !short.contains(where: { $0.rpe != nil }),
            let best = short.max(by: { Self.estimate($0) < Self.estimate($1) }), let load = best.loadLb,
            let reps = best.reps
        else { return nil }
        self.init(setID: best.id, loadLb: load, reps: reps, localDate: day.localDate)
    }

    private static func estimate(_ set: WorkoutSet) -> Double {
        E1RM.epley(loadLb: set.loadLb ?? 0, reps: set.reps ?? 0, rir: 0)
    }
}
