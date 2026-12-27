import Contracts
import Foundation
import SwiftData
import Training

/// A past workout to do again, for a lifter who trains without a program:
/// the lifts it had, each at the sets and load it would open with today.
public struct NextAgain: Equatable, Sendable {
    /// The past workout `WorkoutLog.again` starts from.
    public let workoutID: String
    /// The workout as a day, so Today lists it like a planned one.
    public let day: ProgramDay
    /// When it was last done.
    public let last: Date
    /// False for a workout the lifter never named.
    public let isNamed: Bool
    /// Back after two weeks without a workout: two sets of each lift, unless the lifter wants them all.
    public let isBack: Bool

    public init(workoutID: String, day: ProgramDay, last: Date, isNamed: Bool = true, isBack: Bool = false) {
        self.workoutID = workoutID
        self.day = day
        self.last = last
        self.isNamed = isNamed
        self.isBack = isBack
    }

    /// The workout as it opens today.
    public func opening(allSets: Bool) -> OpeningDay {
        isBack && !allSets ? OpeningDay(day: day.eased, isEasy: true) : OpeningDay(day: day)
    }
}

extension WorkoutLog {
    /// How far back from the newest workout a name still counts as one the lifter rotates through.
    static let rotationDays = 21

    /// The workout to offer next: of those trained in the three weeks up to
    /// the newest, the one trained longest ago, so Upper follows Lower. Nil
    /// with no lifts in any.
    /// - Parameter recent: finished workouts, newest first.
    public func nextAgain(from recent: [Workout], for athlete: Athlete?, at now: Date = .now) -> NextAgain? {
        let lifted = recent.filter { workout in
            workout.exercises.contains { entry in entry.sets.contains { $0.type.isWork && $0.isLogged } }
        }
        guard let newest = lifted.first else { return nil }
        let since = newest.startedAt.addingTimeInterval(-Double(Self.rotationDays) * 86_400)
        var latest: [String: Workout] = [:]
        for workout in lifted where workout.startedAt >= since && latest[workout.name] == nil {
            latest[workout.name] = workout
        }
        guard let last = latest.values.min(by: { $0.startedAt < $1.startedAt }) else { return nil }
        // One cut short comes back whole: the workout it was cut from.
        let whole = ShortMemory(defaults).whole(last.id)
        let past = whole == last.id ? last : workout(whole) ?? last
        let day = planned(past, for: athlete)
        guard !day.prescriptions.isEmpty else { return nil }
        let days = LocalDay.daysBetween(newest.localDate, LocalDate.string(for: now))
        return NextAgain(
            workoutID: past.id, day: day, last: last.startedAt, isNamed: past.name != Self.unnamed,
            isBack: days >= ProgramBook.layoffDays)
    }

    /// The break this workout ended, when it was two weeks or longer.
    func daysAway(before workout: Workout) -> Int? {
        var earlier = WorkoutQuery.completed(in: DateInterval(start: .distantPast, end: workout.startedAt))
        earlier.fetchLimit = 1
        guard let last = Diagnostics.attempt({ try context.fetch(earlier) })?.first else { return nil }
        let days = LocalDay.daysBetween(last.localDate, workout.localDate)
        return days >= ProgramBook.layoffDays ? days : nil
    }

    /// A past workout as a day: its lifts as `again` would start them, each one's id as its slot.
    func planned(_ past: Workout, for athlete: Athlete?) -> ProgramDay {
        ProgramDay(dayKey: past.id, name: past.name, weekday: nil, prescriptions: opening(past, for: athlete))
    }

    /// Starts the workout with this id again, or returns the one already running.
    @discardableResult
    public func again(
        _ workoutID: String, for athlete: Athlete?, at date: Date = .now, size: WorkoutSize = .init()
    ) -> Workout? {
        guard let past = workout(workoutID) else { return activeWorkout() }
        return again(past, for: athlete, at: date, size: size) ?? activeWorkout()
    }

    /// The lifts `again` would start with, at the sets, reps and load each opens at.
    private func opening(_ past: Workout, for athlete: Athlete?) -> [Prescription] {
        let stats = ExerciseStatsQuery.stats(for: Set(past.exercises.map(\.exerciseID)), in: context)
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        return past.orderedExercises.compactMap { old in
            let done = old.sets.count { $0.type.isWork && $0.isLogged }
            guard done > 0, let exercise = Catalog.exercise(old.exerciseID) else { return nil }
            let known = stats[exercise.id]
            let plan = StartingPlan.prescription(
                goal: athlete?.goal ?? .general, experience: athlete?.experience ?? .intermediate,
                mechanic: exercise.mechanic, loadLb: known?.nextLoadLb)
            let reps = known.flatMap { $0.decision == .firstTime ? nil : $0.nextReps } ?? plan.reps
            let start = SlotStart(
                exercise, reps: reps.map { WireRange(min: $0.min, max: $0.max) }, fallback: WireRange(min: 8, max: 12),
                loadLb: known?.nextLoadLb)
            let harder = startFromHarder(
                exercise, over: known?.nextLoadLb, target: (reps, plan.rpe?.max), at: (gym, .now))
            return Prescription(
                slotKey: old.id, exerciseID: exercise.id, sets: done, reps: start.reps,
                target: start.target.opening(at: harder?.loadLb ?? known?.nextLoadLb, measure: known?.nextMeasure),
                rpe: plan.rpe.map { WireRange(min: $0.min, max: $0.max) })
        }
    }
}
