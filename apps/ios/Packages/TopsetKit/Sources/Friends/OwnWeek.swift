import Contracts
import Foundation
import Store
import SwiftData
import Training

/// The lifter's own training this week as the phone knows it, so their face
/// has moved up the mountain or the trail the moment a workout is saved.
struct OwnWeek: Equatable {
    /// The days they lifted, oldest first.
    var days: [String] = []
    /// Working sets finished, warm-ups left out.
    var sets = 0
    /// Of those, the ones in the newest workout.
    var newestSets = 0
    /// How far they walked and ran.
    var metres: Double = 0
    /// How many workouts the program they are on plans this week; nil with none, or in the week it starts part way.
    var planned: Int?

    static func read(in context: ModelContext, now: Date = .now) -> OwnWeek {
        let interval = WeekDays(containing: now).interval
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        let lifts = workouts.filter(lifted).sorted { $0.startedAt < $1.startedAt }
        let outings = [false, true].flatMap { walks in
            RunQuery.runs(in: context, walks: walks, since: interval.start)
        }
        let sets = lifts.map(setsDone)
        return OwnWeek(
            days: Set(lifts.map(\.localDate)).sorted(), sets: Int(sets.reduce(0, +).rounded()),
            newestSets: Int((sets.last ?? 0).rounded()), metres: outings.map(\.metres).reduce(0, +),
            planned: planned(in: context, monday: interval.start, now: now))
    }

    private static func planned(in context: ModelContext, monday: Date, now: Date) -> Int? {
        guard
            let program = Diagnostics.attempt({ try context.fetch(ProgramQuery.all()) })?
                .first(where: { $0.status == .active }),
            let plan = program.current?.plan, let calendar = program.calendar,
            calendar.hasStarted(now: monday), calendar.week(of: now) <= calendar.weeks
        else { return nil }
        return plan.days.count
    }

    /// Whether a workout has more in it than walking and running.
    static func lifted(_ workout: Workout) -> Bool { workout.exercises.contains(where: isLift) }

    private static func isLift(_ exercise: WorkoutExercise) -> Bool {
        !RunExercises.isRun(exercise.exerciseID) && !RunExercises.isWalk(exercise.exerciseID)
    }

    /// Counted as the server counts them, so the two never disagree about a finished week.
    private static func setsDone(_ workout: Workout) -> Double {
        workout.exercises.filter(isLift).reduce(0) { total, exercise in
            total + Adherence.setsDone(exercise.orderedSets.filter(\.isLogged).map(\.input))
        }
    }
}
