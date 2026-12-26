import Foundation
import Training

extension WorkoutLog {
    /// Next time for the lifts a program runs at a percent of a max: the next
    /// week's weight, which the plan already knows, in place of what the
    /// progression rule would do. A first workout sets the max first.
    func percentNextTimes(_ nextTimes: [WorkoutResult.NextTime], after workout: Workout, at date: Date)
        -> [WorkoutResult.NextTime]
    {
        let book = ProgramBook(context: context, defaults: defaults)
        guard workout.programID != nil, let plan = book.activeProgram()?.current?.plan else { return nextTimes }
        // On the way to a max day the build-up sets the next weight too.
        let testing = MaxDayRun.current(defaults, at: date)?.lifts.map(\.exerciseID) ?? []
        let lifts = Set(plan.percentLifts + testing)
        guard !lifts.isDisjoint(with: nextTimes.map(\.exerciseID)) else { return nextTimes }
        book.fillMaxes(after: workout, at: date)
        return nextTimes.map { next in
            guard lifts.contains(next.exerciseID), let opening = book.nextOpening(of: next.exerciseID, at: date),
                opening.isPercent, let load = opening.loadLb
            else { return next }
            var written = next
            written.loadLb = load
            written.reps = opening.reps
            written.because = opening.because
            written.decision = .hold
            written.isPercent = true
            written.climb = Climb()
            return written
        }
    }
}
