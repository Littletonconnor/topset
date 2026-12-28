import Foundation
import SwiftData
import os

extension WorkoutLog {
    /// What one tap has changed so far, waiting for its one save.
    final class Gathering {
        var needsSave = false
        /// How long the one save took, in milliseconds.
        var saveMs = 0.0
        /// Workouts already in the outbox for this tap.
        var queued: Set<String> = []
        var afterSaving: [() -> Void] = []
    }

    /// Makes several changes one save, as when Log on the keypad writes the
    /// weight, the reps, the RPE and the check, then moves the sets to come:
    /// the tap waits on the phone's storage once, and all of it lands or none
    /// does. Use the log passed in; inside another `asOne` it joins that one.
    @discardableResult
    public func asOne<Answer>(_ work: (WorkoutLog) -> Answer) -> Answer {
        guard gathering == nil else { return work(self) }
        let gathering = Gathering()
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
        if gathering?.queued.insert(workout.id).inserted ?? true {
            Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        }
        save()
    }

    func save() {
        if let gathering {
            gathering.needsSave = true
            return
        }
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "workout-log.save")
        }
    }
}
