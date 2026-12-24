import Contracts
import Foundation
import Store
import SwiftData
import Training

/// The lifter's own training this week as the phone knows it, so their plate
/// is on the bar and their face has moved the moment a workout is saved.
struct OwnWeek: Equatable {
    /// The days they lifted, oldest first.
    var days: [String] = []
    /// What they called the last workout of each of those days.
    var names: [String: String] = [:]
    /// How far they walked and ran.
    var metres: Double = 0
    /// How many workouts the program they are on plans this week; nil with none, or in the week it starts part way.
    var planned: Int?

    static func read(in context: ModelContext, now: Date = .now) -> OwnWeek {
        let interval = WeekDays(containing: now).interval
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        let lifts = workouts.filter(lifted)
        let outings = [false, true].flatMap { walks in
            RunQuery.runs(in: context, walks: walks, since: interval.start)
        }
        let names: [String: String] = lifts.sorted { $0.startedAt < $1.startedAt }.reduce(into: [:]) {
            $0[$1.localDate] = $1.name
        }
        return OwnWeek(
            days: Set(lifts.map(\.localDate)).sorted(), names: names, metres: outings.map(\.metres).reduce(0, +),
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
    static func lifted(_ workout: Workout) -> Bool {
        workout.exercises.contains {
            !RunExercises.isRun($0.exerciseID) && !RunExercises.isWalk($0.exerciseID)
        }
    }
}
