import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The set keypad's side of the live workout: which set it types into, and
/// what Log and putting it away do with what was typed.
extension LiveWorkoutScreen {
    /// Opens the keypad on `field` of `set`, keeping what was typed on another set.
    func type(_ set: WorkoutSet, _ field: SetEntry.Field) {
        if let typing, typing.set.id == set.id {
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
        guard let typing, typing.canLog else { return }
        self.typing = nil
        let wasLogged = typing.set.isLogged
        commit(typing.set, typing.values)
        if wasLogged { leaveAfterTyping() }
    }

    /// Hidden, swiped down, the page tapped or scrolled, another set tapped
    /// or another lift opened: keeps what
    /// was typed without logging. A number left blank keeps the set's own.
    func putKeypadAway() {
        guard let typing else { return }
        self.typing = nil
        save(typing.set, typing.values, keepingBlanks: true)
        leaveAfterTyping()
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
        if typing?.set.id == set.id {
            logTyped()
            return
        }
        putKeypadAway()
        toggle(set, via: .row)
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

    /// What goes on each side of the bar for a set as it stands, on straight-bar
    /// lifts: read while resting, before the keypad is ever opened.
    func plates(for set: WorkoutSet) -> String? {
        guard let loadLb = set.loadLb, let id = set.exercise?.exerciseID,
            Catalog.exercise(id)?.usesStraightBar == true
        else { return nil }
        return PlateMath.hint(loadLb: loadLb, gym: gym)
    }

    /// Saves what the keypad holds and, for a set not yet logged, logs it.
    func commit(_ set: WorkoutSet, _ values: SetEntry.Values) {
        let firstRating = save(set, values, keepingBlanks: false)
        guard !set.isLogged else {
            // RPE added after the check moves the sets still to come, as logging
            // does. A correction never moves them again.
            if firstRating, set.rpe != nil { adjustLoads(after: set) }
            return
        }
        if hold?.setID == set.id { hold = nil }
        toggle(set, via: .row, timing: false)
    }

    /// Writes the typed numbers to the set; true when it gave the set its first RPE.
    @discardableResult
    private func save(_ set: WorkoutSet, _ values: SetEntry.Values, keepingBlanks: Bool) -> Bool {
        let values = keepingBlanks ? Self.filled(values, from: set.input) : values
        if values.loadLb != set.loadLb || values.reps != set.reps {
            log.update(set, loadLb: values.loadLb, reps: values.reps)
        }
        if values.durationS != nil || values.distanceM != nil,
            values.durationS != set.durationS || values.distanceM != set.distanceM
        {
            log.measure(set, durationS: values.durationS, distanceM: values.distanceM)
        }
        let firstRating = Self.isFirstRating(was: set.rpe, now: values.rpe)
        if values.rpe != set.rpe { log.rate(set, rpe: values.rpe) }
        if let loadLb = values.loadLb { carry(loadLb, after: set) }
        return firstRating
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

    /// True when the keypad gives a set its first RPE, not a correction.
    static func isFirstRating(was: Double?, now: Double?) -> Bool {
        was == nil && now != nil
    }

    /// Which lifts are still finding their weight and each lift's best so
    /// far, read once when the lifts change, so a tap never waits on a fetch.
    func loadCalibration() {
        calibrations = log.unsureLifts(in: workout)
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
    }

    /// A weight typed on a set fills the same kind of sets after it that
    /// have none yet, so a first time on a lift is one weight, then checks.
    private func carry(_ loadLb: Double, after set: WorkoutSet) {
        let sets = set.exercise?.orderedSets ?? []
        guard let index = sets.firstIndex(where: { $0.id == set.id }) else { return }
        for later in sets[(index + 1)...] where !later.isLogged && later.loadLb == nil && later.type == set.type {
            log.update(later, loadLb: loadLb, reps: later.reps)
        }
    }
}
