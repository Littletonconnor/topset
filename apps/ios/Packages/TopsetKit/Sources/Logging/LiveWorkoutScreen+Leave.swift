import DesignSystem
import Store
import SwiftUI

/// Leaving a finished lift. The page moves to the next lift with sets left
/// once the last set is logged, after a moment when that set still has
/// something to say: a new best to see, or an effort to add with one tap.
extension LiveWorkoutScreen {
    /// A finished lift whose page is about to move on.
    struct Leaving: Equatable {
        let exerciseID: WorkoutExercise.ID
        let pause: Duration
    }

    /// The lift's last set, or the superset's, was just logged: move on now,
    /// or after a pause.
    func leave(after set: WorkoutSet) {
        guard let exercise = set.exercise else { return }
        if exercise.isCircuit { return followRounds(after: set) }
        let progress = WorkoutProgress(workout)
        guard progress.block(of: open)?.contains(where: { $0.exercise.id == exercise.id }) == true,
            progress.isBlockDone(exercise.id)
        else { return }
        let asks = set.rpe == nil && !isAttempt(set) && RestPolicy.asksForRPE(after: set, athlete: athlete)
        guard let pause = Self.pause(after: logCue, asksRPE: asks) else {
            moveOn(from: exercise.id)
            return
        }
        leaving = Leaving(exerciseID: exercise.id, pause: pause)
    }

    /// How long a finished lift stays on screen: long enough to read a new
    /// best, or to reach Add RPE; nil moves on at once.
    static func pause(after cue: Cue, asksRPE: Bool) -> Duration? {
        if cue == .newBest { return .seconds(2.5) }
        return asksRPE ? .seconds(2) : nil
    }

    /// Waits out the pause. A keypad opened meanwhile holds the page until it closes.
    func followLeaving() async {
        guard let leaving else { return }
        try? await Task.sleep(for: leaving.pause)
        guard !Task.isCancelled, typing == nil else { return }
        moveOn(from: leaving.exerciseID)
    }

    /// The keypad closed on the lift about to be left: its effort is in.
    func leaveAfterTyping() {
        if let leaving { moveOn(from: leaving.exerciseID) }
    }

    /// Opens the next lift with sets left; the last lift stays once all are done.
    func moveOn(from id: WorkoutExercise.ID) {
        leaving = nil
        open = WorkoutProgress(workout).nextOpen(after: id)?.exercise.id
    }
}
