import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// What one tap has changed so far, waiting for its one save.
    final class Gathering {
        var needsSave = false
        /// How long the one save took, in milliseconds.
        var saveMs = 0.0
        /// Workouts already in the outbox for this tap.
        var queued: Set<String> = []
        var afterSaving: [() -> Void] = []
        /// Workouts whose lifts not begun are kept once this tap is saved.
        var kept: Set<String> = []
        /// The lifter, read once for the tap and before it changes anything: a
        /// read made with changes waiting goes through every one of them.
        let lifter: Athlete?
        /// Their gym, read with them.
        let gym: GymInput
        /// Lifts whose months of sets this tap had to read.
        var liftsRead = 0

        @MainActor
        init(_ profile: Profile) {
            lifter = profile.current()
            gym = Athlete.gym(of: lifter, in: profile.context)
        }
    }

    /// Makes several changes one save, as when Log on the keypad writes the
    /// weight, the reps, the RPE and the check, then moves the sets to come:
    /// the tap waits on the phone's storage once, and all of it lands or none
    /// does. Use the log passed in; inside another `asOne` it joins that one.
    @discardableResult
    public func asOne<Answer>(_ work: (WorkoutLog) -> Answer) -> Answer {
        guard gathering == nil else { return work(self) }
        let gathering = Gathering(Profile(context: context))
        var gathered = self
        gathered.gathering = gathering
        let answer = work(gathered)
        if gathering.needsSave {
            let watch = Stopwatch()
            save()
            gathering.saveMs = watch.total
        }
        for each in gathering.afterSaving { each() }
        return answer
    }

    /// Runs `work` once what was changed is saved: now, or at the end of `asOne`.
    func afterSaving(_ work: @escaping () -> Void) {
        guard let gathering else { return work() }
        gathering.afterSaving.append(work)
    }

    /// Marks the workout changed, queues it for sync and saves, in one step.
    /// A finished workout's slots are judged again from its sets.
    func commit(_ workout: Workout, at date: Date = .now) {
        if workout.status == .completed { judgeSlots(of: workout) }
        workout.touch(at: date)
        queue(workout, at: date)
        save()
        if gathering?.kept.insert(workout.id).inserted ?? true {
            afterSaving { [defaults] in UnstartedLifts.keep(workout, in: defaults) }
        }
    }

    /// Puts the workout in the outbox, once for each tap. A tap that changes
    /// sets calls it first, because finding the outbox's row is quickest with nothing else waiting.
    func queue(_ workout: Workout, at date: Date = .now) {
        if gathering?.queued.insert(workout.id).inserted ?? true {
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        }
    }

    /// The gym the lifter's loads are snapped to.
    var gymInput: GymInput { gathering?.gym ?? Athlete.gym(of: lifter, in: context) }

    func save() {
        if let gathering {
            gathering.needsSave = true
            return
        }
        SaveWatch.shared.save { try context.save() }
    }
}
