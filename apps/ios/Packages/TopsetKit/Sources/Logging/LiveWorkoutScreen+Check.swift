import Foundation
import Store
import SwiftUI
import Training

/// The check's side of the live workout: logging a set, taking it back,
/// and the hold timer that a plank's check starts and its stop square logs.
extension LiveWorkoutScreen {
    /// The check: logs a planned set as shown, or takes a logged one back.
    /// A set missing a number it needs (a weight, a time) opens the keypad
    /// instead, so nothing is logged as "–". On a hold, the row's check runs
    /// the hold timer and its stop square logs what was held; `timing`
    /// false logs as shown, as the keypad's Log does.
    func toggle(_ set: WorkoutSet, via: WorkoutSet.Via, timing: Bool = true) {
        if timing, via == .row, !set.isLogged, set.exercise?.isHold == true {
            runHold(set)
            return
        }
        if !set.isLogged, let missing = missingField(set) {
            type(set, missing)
            return
        }
        goNext = false
        guard !set.isLogged else {
            log.unlog(set)
            if rpeSet?.id == set.id { rpeSet = nil }
            return
        }
        restExercise = set.exercise?.name
        restOverAt = nil
        // In a superset the next lift of the round follows straight away, and
        // after a lift's last set the next exercise does: no rest runs on.
        let roundContinues = SupersetOrder.roundContinues(after: set)
        if roundContinues || RestPolicy.endsLift(set), workout.restEndsAt != nil { log.endRest(of: workout) }
        log.log(set, via: via, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
        goNext = roundContinues
        logCue = cueAfterLogging(set, endsLift: RestPolicy.endsLift(set) && !roundContinues)
        logTick += 1
        rpeSet = RestPolicy.asksForRPE(after: set, athlete: athlete) ? set : nil
        adjustLoads(after: set)
        advance(from: set.exercise)
    }

    /// The lift's last set, or the superset's, was just logged: fold it and
    /// open the next one with sets left.
    private func advance(from exercise: WorkoutExercise?) {
        let progress = WorkoutProgress(workout)
        guard let exercise, progress.block(of: open)?.contains(where: { $0.exercise.id == exercise.id }) == true,
            progress.isBlockDone(exercise.id)
        else { return }
        open = progress.nextOpen(after: exercise.id)?.exercise.id
    }

    /// Starts the hold on `set`, or stops the one running on it and logs
    /// the seconds held. Stopped during the 3-2-1, nothing is logged.
    func runHold(_ set: WorkoutSet) {
        let now = Date.now
        guard let running = hold, running.setID == set.id else {
            hold = HoldTimer(setID: set.id, tappedAt: now, targetS: set.input.durationS ?? plannedSeconds(set))
            return
        }
        hold = nil
        let held = running.held(at: now)
        guard running.countdown(at: now) == nil, held > 0 else { return }
        log.measure(set, durationS: held, distanceM: set.distanceM)
        toggle(set, via: .row, timing: false)
    }

    /// Taps each second of the lead-in and once at the planned time, so a
    /// lifter holding a plank needn't watch the phone.
    func followHold() async {
        guard let hold else { return }
        while let count = hold.countdown(at: .now), count > 0 {
            holdTick += 1
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
        }
        guard let reaches = hold.reachesTargetAt else { return }
        let wait = reaches.timeIntervalSinceNow
        if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
        guard !Task.isCancelled, self.hold == hold else { return }
        holdDoneTick += 1
    }

    /// A hold's planned seconds, from the lift's plan, when the set has none typed.
    private func plannedSeconds(_ set: WorkoutSet) -> Double? {
        set.exercise?.measure?.seconds?.min
    }
}
