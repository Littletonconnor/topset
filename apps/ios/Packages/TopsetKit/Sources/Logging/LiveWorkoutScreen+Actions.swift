import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// Everything that opens over the live workout.
    enum Sheet: Identifiable {
        case edit(WorkoutSet, SetEntry.Field)
        case setOptions(WorkoutSet)
        case history(WorkoutExercise)
        case swap(WorkoutExercise)
        case note(WorkoutExercise)
        /// The note pinned to the lift, opened from its line under the name.
        case pinnedNote(WorkoutExercise)
        case warmUp(WorkoutExercise)
        /// Superset with… on a lift on its own; Edit superset on one in a superset.
        case superset(WorkoutExercise)
        case link(WorkoutLink)
        case picker
        case rest

        var id: String {
            switch self {
            case .edit(let set, _): "edit-\(set.id)"
            case .setOptions(let set): "set-\(set.id)"
            case .history(let exercise): "history-\(exercise.id)"
            case .swap(let exercise): "swap-\(exercise.id)"
            case .note(let exercise): "note-\(exercise.id)"
            case .pinnedNote(let exercise): "pinned-note-\(exercise.id)"
            case .warmUp(let exercise): "warm-up-\(exercise.id)"
            case .superset(let exercise): "superset-\(exercise.id)"
            case .link(let link): "link-\(link.hashValue)"
            case .picker: "picker"
            case .rest: "rest"
            }
        }
    }

    var log: WorkoutLog { WorkoutLog(context: context) }

    /// The check: logs a planned set as shown, or takes a logged one back.
    /// A set that needs a weight and has none opens the keypad instead, so
    /// nothing is logged as "–".
    func toggle(_ set: WorkoutSet, via: WorkoutSet.Via) {
        if !set.isLogged, set.loadLb == nil, SetEntrySheet.needsWeight(set) {
            sheet = .edit(set, .weight)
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
        // In a superset the next lift of the round follows straight away.
        let roundContinues = SupersetOrder.roundContinues(after: set)
        if roundContinues, workout.restEndsAt != nil { log.endRest(of: workout) }
        log.log(set, via: via, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
        goNext = roundContinues
        logTick += 1
        rpeSet = RestPolicy.asksForRPE(after: set, athlete: athlete, calibrating: calibrating(set)) ? set : nil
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

    func skip(_ exercise: WorkoutExercise) {
        let wasOpen = exercise.id == open
        log.skip(exercise)
        if wasOpen { open = WorkoutProgress(workout).opening }
    }

    func remove(_ exercise: WorkoutExercise) {
        let wasOpen = exercise.id == open
        log.remove(exercise)
        if wasOpen { open = WorkoutProgress(workout).opening }
    }

    /// Finish straight away when every set is logged; otherwise say what's left
    /// first. With no working set logged there's nothing to save, so offer to discard.
    func askToFinish() {
        let progress = WorkoutProgress(workout)
        if !WorkoutLog.hasWorkingSet(in: workout) {
            confirmingDiscard = true
        } else if progress.loggedCount < progress.totalCount {
            confirmingFinish = true
        } else {
            finish()
        }
    }

    var discardMessage: String {
        guard WorkoutProgress(workout).loggedCount > 0 else {
            return String(localized: "No sets are logged yet, so no workout is saved.")
        }
        return String(localized: "Only warm-ups are logged. Log a working set to save this workout.")
    }

    var finishMessage: String {
        let left = WorkoutLog.setsLeft(in: workout)
        guard left != 1 else {
            return String(localized: "1 set isn't logged. It's left out of the workout you save.")
        }
        return String(localized: "\(left) sets aren't logged. They're left out of the workout you save.")
    }

    func rate(_ rpe: Double?) {
        if let set = rpeSet, let rpe {
            // A warm-up's answer can sit below the scale: it moves the loads, the set keeps at least 6.
            let warmUp = set.type == .warmup
            log.rate(set, rpe: warmUp ? RPE.warmUpStored(rpe) : rpe)
            adjustLoads(after: set, warmupRpe: warmUp ? rpe : nil)
        }
        rpeSet = nil
    }

    func finish() {
        RestNotification.cancel()
        WorkoutActivity.end(workoutID: workout.id)
        // finish(_:) discards a workout with no working set; askToFinish asks before that.
        if let result = log.finish(workout) {
            onFinished(result)
        } else {
            onDiscarded()
        }
    }

    func discard() {
        WorkoutActivity.end(workoutID: workout.id)
        RestNotification.cancel()
        log.discard(workout)
        onDiscarded()
    }

    /// Shows the rest in the dock until it reaches zero, with a light tap at
    /// 3, 2 and 1; then a strong one, and the dock turns into "Go" with the
    /// next set's Log button until a set is logged, it's closed, or five
    /// minutes pass.
    func waitForRestToEnd() async {
        let remaining = workout.restEndsAt?.timeIntervalSinceNow ?? 0
        resting = remaining > 0
        guard remaining > 0 else { return }
        restOverAt = nil
        for mark in RestPolicy.countdownMarks(remaining: remaining) {
            let wait = (workout.restEndsAt?.timeIntervalSinceNow ?? 0) - mark
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            guard !Task.isCancelled else { return }
            if mark > 0 { restCountTick += 1 }
        }
        resting = false
        restOverTick += 1
        let over = Date.now
        restOverAt = over
        try? await Task.sleep(for: .seconds(RestDock.overLimit))
        if !Task.isCancelled, restOverAt == over { restOverAt = nil }
    }

    @ViewBuilder
    func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .edit(let set, let field):
            SetEntrySheet(entryContext(set), field: field) { load, reps, rpe in
                commit(set, loadLb: load, reps: reps, rpe: rpe)
            }
        case .setOptions(let set):
            setOptions(set)
        case .history(let exercise):
            LiftHistorySheet(exercise: exercise, links: links)
        case .swap(let exercise):
            SwapSheet(exercise: exercise, plan: exercise.slotKey == nil ? nil : plan) { choice, fromNowOn in
                swap(exercise, to: choice, fromNowOn: fromNowOn)
            }
        case .link(let link):
            links.content(link) { entry in savedFromNowOn(entry) }
        case .superset(let exercise):
            supersetSheet(exercise)
        case .note(let exercise):
            noteSheet(exercise, editingPin: false)
        case .pinnedNote(let exercise):
            noteSheet(exercise, editingPin: true)
        case .warmUp(let exercise):
            WarmUpSheet(exercise: exercise) { on in Motion.animate(.layout) { log.setWarmUps(exercise, on: on) } }
        case .rest:
            RestTimerSheet(
                workout: workout,
                exercise: restExercise,
                upNext: WorkoutProgress(workout).current.map(upNextLine),
                onAdjust: { log.adjustRest(of: workout, by: $0) },
                onSkip: { log.endRest(of: workout) }
            )
        case .picker:
            ExercisePicker { exercise in
                let added = log.add(exercise, to: workout, for: athlete)
                open = added.id
            }
        }
    }

    private func setOptions(_ set: WorkoutSet) -> some View {
        let label = label(of: set)
        var options: [OptionsSheet.Option] = [
            .init(title: "Change weight and reps", systemImage: "slider.horizontal.3") {
                self.sheet = .edit(set, .weight)
            },
            set.type == .warmup
                ? .init(title: "Make it a working set", systemImage: "flame") { log.setType(set, .working) }
                : .init(title: "Make it a warm-up", systemImage: "thermometer.low") { log.setType(set, .warmup) },
        ]
        if set.isLogged {
            options.append(
                .init(title: "Mark as not done", systemImage: "arrow.uturn.backward") { toggle(set, via: .row) })
        }
        return OptionsSheet(
            title: label.hasPrefix("W") ? "Warm-up" : "Set \(label)",
            options: options,
            destructive: ("Delete set", "Delete this set?", { log.delete(set) })
        )
    }
}
