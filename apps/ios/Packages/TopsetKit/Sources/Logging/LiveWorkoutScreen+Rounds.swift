import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A HIIT workout's clock: a timed move starts as its rest ends and is logged as its time is up, so a round goes
/// by with no tap. Each move has a page of its own, and the page goes to the next one during the rest.
extension LiveWorkoutScreen {
    /// After a set of a HIIT workout's move: on to the next move's page, and straight into it with no rest set.
    func followRounds(after set: WorkoutSet) {
        leaving = nil
        guard let lift = set.exercise, open == nil || open == lift.id else { return }
        guard let next = WorkoutProgress(workout).current else { return }
        open = next.exercise?.id
        if workout.restEndsAt == nil { startNextMove(HoldStart(at: .now, leadIn: false)) }
    }

    /// When the next timed move's clock starts, and whether 3-2-1 comes first.
    struct HoldStart {
        let at: Date
        let leadIn: Bool
    }

    /// Starts the clock on the next set when it is a HIIT workout's timed move. One the lifter was away for the
    /// whole of waits for them instead.
    func startNextMove(_ start: HoldStart) {
        guard hold == nil, typing == nil, let next = WorkoutProgress(workout).current, let lift = next.exercise,
            lift.isCircuit, lift.isHold, SetCheck.missingField(next) == nil
        else { return }
        let target = next.durationS ?? plannedSeconds(next)
        guard start.at.addingTimeInterval(target ?? 0) > .now else { return }
        hold =
            start.leadIn
            ? HoldTimer(setID: next.id, tappedAt: start.at, targetS: target)
            : HoldTimer(setID: next.id, startsAt: start.at, targetS: target)
    }

    /// Rest skipped: a timed move comes after 3-2-1.
    func skipRest() {
        restOverAt = nil
        goNext = false
        log.endRest(of: workout)
        startNextMove(HoldStart(at: .now, leadIn: true))
    }

    /// Whether the clock is on a HIIT workout's move, which it ends itself.
    func isRounds(_ hold: HoldTimer) -> Bool {
        workout.exercises.contains { lift in lift.isCircuit && lift.sets.contains { $0.id == hold.setID } }
    }

    /// Light taps at 3, 2 and 1 left, then the set is logged for its planned time and the rest starts.
    func followRound(_ hold: HoldTimer) async {
        guard let reaches = hold.reachesTargetAt, let target = hold.targetS else { return }
        for mark in RestPolicy.countdownMarks(remaining: reaches.timeIntervalSinceNow) {
            let wait = reaches.timeIntervalSinceNow - mark
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled, self.hold == hold else { return }
            if mark > 0 { holdTick += 1 }
        }
        holdDoneTick += 1
        stop(hold, at: .now, reached: target)
    }
}
