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
    /// Whole minutes of every kind of cardio.
    var cardioMinutes = 0
    /// How many workouts the program they are on plans this week; nil with none, or in the week it starts part way.
    var planned: Int?

    static func read(in context: ModelContext, now: Date = .now) -> OwnWeek {
        let interval = WeekDays(containing: now).interval
        // One read for lifts and outings alike: walking each workout's exercises
        // and their sets reads the store once for every one of them.
        let sets = Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: interval)) } ?? []
        var metres = 0.0
        var cardioSeconds = 0.0
        var lifts: [String: (workout: Workout, sets: Double)] = [:]
        for group in Dictionary(grouping: sets, by: { $0.exercise?.persistentModelID }).values {
            guard let exercise = group.first?.exercise, let workout = exercise.workout, workout.status == .completed
            else { continue }
            let logged = group.filter(\.isLogged)
            if CardioExercises.isCardio(exercise.exerciseID) {
                let done = logged.filter(\.type.isWork)
                cardioSeconds += done.compactMap(\.durationS).reduce(0, +)
                if CardioExercises.isOnFoot(exercise.exerciseID) {
                    metres += done.compactMap(\.distanceM).reduce(0, +)
                }
            } else {
                // Counted as the server counts them, so the two never disagree about a finished week.
                lifts[workout.id, default: (workout, 0)].sets += Adherence.setsDone(logged.map(\.input))
            }
        }
        let newest = lifts.values.max { $0.workout.startedAt < $1.workout.startedAt }
        return OwnWeek(
            days: Set(lifts.values.map { $0.workout.localDate }).sorted(),
            sets: Int(lifts.values.reduce(0) { $0 + $1.sets }.rounded()),
            newestSets: Int((newest?.sets ?? 0).rounded()), metres: metres,
            cardioMinutes: Int((cardioSeconds / 60).rounded()),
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
}
