import DesignSystem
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
    /// false logs as shown, as the keypad's Log does, `with` the log that
    /// already holds what was typed.
    func toggle(_ set: WorkoutSet, via: WorkoutSet.Via, timing: Bool = true, with typed: WorkoutLog? = nil) {
        if timing, via == .row, !set.isLogged, set.exercise?.isHold == true {
            runHold(set)
            return
        }
        if !set.isLogged, let missing = SetCheck.missingField(set) {
            type(set, missing)
            return
        }
        goNext = false
        leaving = nil
        guard !set.isLogged else {
            (typed ?? log).unlog(set)
            return
        }
        restOverAt = nil
        let roundContinues = SupersetOrder.roundContinues(after: set)
        let isCircuit = set.exercise?.isCircuit == true
        (typed ?? log).asOne { log in
            SetCheck.log(set, via: via, with: log, athlete: athlete)
            goNext = SetCheck.goesStraightOn(after: set)
            logCue = cueAfterLogging(set, endsLift: RestPolicy.endsLift(set) && !roundContinues)
            logTick += 1
            // An attempt's answer picks the next one, not the sets' own rules.
            if !isAttempt(set), !isCircuit { adjustLoads(after: set, with: log) }
        }
        leave(after: set)
    }

    /// VoiceOver's two-finger double tap, wherever its cursor is: Log on the
    /// keypad, else the check of the set in the card on screen, else Finish. It says what was
    /// logged and what comes next; a new best says that itself.
    func logByMagicTap() {
        if typing != nil { return logTyped() }
        let progress = WorkoutProgress(workout)
        let row = shownRow(ExerciseRow.rows(progress.blocks), progress)
        guard let set = progress.toCheck(on: row, chosen: chosenLift) else { return askToFinish() }
        let title = WorkoutProgress.title(ofLabel: label(of: set))
        toggle(set, via: .row)
        guard set.isLogged, logCue != .newBest else { return }
        let next = WorkoutProgress(workout).current.map { String(localized: "Next: \(upNextLine($0))") }
        let line = [String(localized: "\(title) logged."), next].compactMap { $0 }.joined(separator: " ")
        AccessibilityNotification.Announcement(line).post()
    }

    /// Starts the hold on `set`, or stops the one running on it and logs
    /// the seconds held. Stopped during the 3-2-1, nothing is logged.
    func runHold(_ set: WorkoutSet) {
        let now = Date.now
        let running = hold
        let here = open
        if let running { stop(running, at: now) }
        guard running?.setID != set.id else { return }
        // Ready before the clock in a HIIT workout: the rest gives way to the move.
        if set.exercise?.isCircuit == true, workout.restEndsAt != nil { log.endRest(of: workout) }
        if running != nil {
            leaving = nil
            open = here
        }
        hold = HoldTimer(setID: set.id, tappedAt: now, targetS: set.input.durationS ?? plannedSeconds(set))
    }

    /// Logs the seconds held on the hold's own set. Another hold started over
    /// it stops it the same way, and the page stays where that one was tapped.
    /// - Parameter reached: the planned seconds, when the clock got there on its own.
    func stop(_ running: HoldTimer, at now: Date, reached: Double? = nil) {
        hold = nil
        let held = reached ?? running.held(at: now)
        let sets = workout.orderedExercises.flatMap(\.orderedSets)
        guard running.countdown(at: now) == nil, held > 0,
            let set = sets.first(where: { $0.id == running.setID && !$0.isLogged })
        else { return }
        log.asOne { log in
            log.measure(set, durationS: held, distanceM: set.distanceM)
            toggle(set, via: .row, timing: false, with: log)
        }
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
        if isRounds(hold) { return await followRound(hold) }
        guard let reaches = hold.reachesTargetAt else { return }
        let wait = reaches.timeIntervalSinceNow
        // Picked up again past its time: the tap for it is long over.
        guard wait > 0 else { return }
        try? await Task.sleep(for: .seconds(wait))
        guard !Task.isCancelled, self.hold == hold else { return }
        holdDoneTick += 1
    }

    /// A hold's planned seconds, from the lift's plan, when the set has none typed.
    func plannedSeconds(_ set: WorkoutSet) -> Double? {
        set.exercise?.measure?.seconds?.min
    }
}
