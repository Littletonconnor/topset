import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The set keypad's side of the live workout: which set it types into, and
/// what Log and putting it away do with what was typed.
extension LiveWorkoutScreen {
    /// The keypad's set while it is in the workout: one deleted under it, here
    /// or by a change synced from elsewhere, can't be read or written.
    var shownTyping: SetTyping? { typing.flatMap { $0.set.isGone ? nil : $0 } }

    /// Opens the keypad on `field` of `set`, keeping what was typed on another set.
    func type(_ set: WorkoutSet, _ field: SetEntry.Field) {
        if let typing = shownTyping, typing.set.id == set.id {
            self.typing?.entry.focus(SetTyping.opening(field, fields: typing.fields, asksRPE: typing.asksRPE))
            return
        }
        if set.exercise?.id != leaving?.exerciseID { leaving = nil }
        putKeypadAway()
        typing = SetTyping(set, field: field, asksRPE: RestPolicy.asksForRPE(after: set, athlete: athlete))
    }

    /// Log on the keypad's bar, or the check of the row it types into:
    /// saves what was typed and logs the set, or saves a logged one.
    func logTyped() {
        guard let typing = shownTyping, typing.canLog else { return }
        self.typing = nil
        let wasLogged = typing.set.isLogged
        commit(typing.set, typing.values)
        guard wasLogged else { return askLeft(after: typing.set) }
        leaveAfterTyping()
    }

    /// Hidden, swiped down, the page tapped or scrolled, another set tapped
    /// or another lift opened: keeps what
    /// was typed without logging. A number left blank keeps the set's own.
    func putKeypadAway() {
        let shown = shownTyping
        typing = nil
        guard let shown else { return }
        log.asOne { log in save(shown.set, shown.values, keepingBlanks: true, with: log) }
        leaveAfterTyping()
    }

    /// Another lift opened: the keypad goes, unless it types into that lift.
    func putKeypadAwayFromOtherLifts() {
        let here = WorkoutProgress(workout).block(of: open)?.map(\.exercise.id) ?? []
        guard let lift = shownTyping?.set.exercise?.id, here.contains(lift) else { return putKeypadAway() }
    }

    /// The app is leaving the screen, where iOS or the lifter can end it, or
    /// the workout is closing: what was typed is saved to the set, and the
    /// keypad stays up for the way back.
    func keepTyped() {
        guard let typing = shownTyping else { return }
        log.asOne { log in save(typing.set, typing.values, keepingBlanks: true, with: log) }
    }

    /// A tap on an effort key. On a set already logged that is the whole
    /// answer, so it saves and puts the keypad away; before, it waits for Log.
    func pick(rpe value: Double) {
        typing?.entry.pick(rpe: value)
        if let typing, typing.set.isLogged, typing.entry.rpe != nil { logTyped() }
    }

    /// A set's check: Log for the set the keypad types into, else logs the
    /// set as planned or takes a logged one back.
    func check(_ set: WorkoutSet) {
        if shownTyping?.set.id == set.id {
            logTyped()
            return
        }
        putKeypadAway()
        toggle(set, via: .row)
        askLeft(after: set)
    }

    func keypad(_ typing: SetTyping) -> some View {
        SetKeypad(
            typing: typing,
            label: label(of: typing.set),
            plates: plates(for: typing),
            restEndsAt: workout.restEndsAt,
            actions: .init(
                key: { key in self.typing?.entry.press(key) },
                pick: { value in pick(rpe: value) },
                move: { field in self.typing?.entry.focus(field) },
                log: { logTyped() },
                close: { putKeypadAway() }
            )
        )
    }

    /// The keypad's plate line for the set being typed.
    func plates(for typing: SetTyping) -> SetKeypad.Plates? {
        let exercise = typing.set.exercise.flatMap { Catalog.exercise($0.exerciseID) }
        return SetKeypad.Plates(
            straightBar: exercise?.usesStraightBar ?? false, field: typing.field, loadLb: typing.entry.loadLb, gym: gym)
    }

    /// What to add to the bar or take off it for a set, after the lift's last
    /// logged one, never one whose weight looks like a slip, on straight-bar lifts: read while resting.
    func toLoad(for set: WorkoutSet) -> PlatesToLoad? {
        guard let loadLb = set.loadLb, let lift = set.exercise,
            Catalog.exercise(lift.exerciseID)?.usesStraightBar == true
        else { return nil }
        let last = lift.sets.filter { $0.isLogged && !$0.loadInDoubt }.max {
            ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast)
        }
        // On max day the bar may still hold a missed attempt, which is no logged set; and two
        // barbell lifts in a superset may share one bar. Then the whole side is named.
        let shares = lift.supersetLifts.count { Catalog.exercise($0.exerciseID)?.usesStraightBar == true } > 1
        return PlatesToLoad(loadLb: loadLb, onBarLb: isAttempt(set) || shares ? nil : last?.loadLb, gym: gym)
    }

    /// The whole bar in words, for the rest timer's sheet and the warm-ups.
    func plates(for set: WorkoutSet) -> String? { Self.plates(for: set, gym: gym) }

    static func plates(for set: WorkoutSet, gym: GymInput) -> String? {
        guard let loadLb = set.loadLb, let id = set.exercise?.exerciseID,
            Catalog.exercise(id)?.usesStraightBar == true
        else { return nil }
        return PlateMath.hint(loadLb: loadLb, gym: gym)
    }

    /// Saves what the keypad holds and, for a set not yet logged, logs it.
    func commit(_ set: WorkoutSet, _ values: SetEntry.Values) {
        log.asOne { log in
            let movesNext = save(set, values, keepingBlanks: false, with: log)
            guard !set.isLogged else {
                // RPE added after the check, or corrected to a harder one, moves the
                // sets still to come, as logging does.
                if movesNext, !isAttempt(set) {
                    adjustLoads(after: set, with: log)
                } else {
                    offerHeavier(after: set, with: log)
                }
                return
            }
            if hold?.setID == set.id { hold = nil }
            toggle(set, via: .row, timing: false, with: log)
        }
    }

    /// Writes the typed numbers to the set; true when its new RPE may move the sets to come.
    @discardableResult
    private func save(_ set: WorkoutSet, _ values: SetEntry.Values, keepingBlanks: Bool, with log: WorkoutLog)
        -> Bool
    {
        let values = keepingBlanks ? Self.filled(values, from: set.input) : values
        let planned = set.loadLb
        if values.loadLb != set.loadLb || values.reps != set.reps {
            log.update(set, loadLb: values.loadLb, reps: values.reps)
        }
        // Saved again as it was: the lifter looked, and the weight is right.
        if !keepingBlanks, set.loadInDoubt, values.loadLb == planned { log.confirmLoad(of: set) }
        if values.durationS != nil || values.distanceM != nil,
            values.durationS != set.durationS || values.distanceM != set.distanceM
        {
            log.measure(set, durationS: values.durationS, distanceM: values.distanceM)
        }
        let movesNext = Self.ratingMovesNext(was: set.rpe, now: values.rpe)
        if values.rpe != set.rpe { log.rate(set, rpe: values.rpe) }
        if let loadLb = values.loadLb { log.carry(loadLb, from: planned, after: set) }
        return movesNext
    }

    /// The typed values with each blank number taken from the set, so
    /// putting the keypad away never empties a number.
    static func filled(_ values: SetEntry.Values, from set: SetInput) -> SetEntry.Values {
        SetEntry.Values(
            loadLb: values.loadLb ?? set.loadLb,
            reps: values.reps ?? set.reps,
            durationS: values.durationS ?? set.durationS,
            distanceM: values.distanceM ?? set.distanceM,
            rpe: values.rpe ?? set.rpe)
    }

    /// True when the keypad gives a set its first RPE, or a harder one than
    /// it had: an 8 corrected to 9 eases the next set as a 9 would have.
    static func ratingMovesNext(was: Double?, now: Double?) -> Bool {
        guard let now else { return false }
        return was.map { now > $0 } ?? true
    }

    /// Which lifts are still finding their weight and each lift's best so
    /// far, read once when the lifts change, so a tap never waits on a fetch.
    func loadCalibration() {
        calibrations = log.readingOnce(openingReads ?? FirstLoadReads()).unsureLifts(in: workout)
        gym = log.gym
        let exercises = workout.orderedExercises
        let ids = Set(exercises.map(\.exerciseID))
        priorBests = ExerciseStatsQuery.bestE1RMs(for: ids, in: context)
        decided = ExerciseStatsQuery.decisions(for: ids, in: context)
        let back = ExerciseStatsQuery.backFromBreak(ids, on: workout.startedAt, in: context)
        backFromBreak = back
        if practice == nil { oftenTaken = TakenLifts.often(on: workout.startedAt) }
        let first = exercises.first { TakenLiftNotice.canBeTaken($0) }
        if ScreenTour.current == "workout-taken", let first {
            oftenTaken = [first.exerciseID]
            open = first.id
        }
        firstBackFromBreak = exercises.first { back.contains($0.exerciseID) }?.id
        readHeavier()
    }

    /// The same lifts read through the lifter's rating offset, once it is
    /// learned: the sessions read as the workout opened, judged again.
    func readThroughOffset() {
        calibrations = log.readingOnce(openingReads ?? FirstLoadReads()).unsureLifts(in: workout)
        openingReads = nil
    }
}
