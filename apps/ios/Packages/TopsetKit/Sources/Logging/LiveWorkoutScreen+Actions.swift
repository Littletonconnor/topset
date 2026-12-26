import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training
import UIKit

extension LiveWorkoutScreen {
    /// Everything that opens over the live workout.
    enum Sheet: Identifiable {
        case history(WorkoutExercise)
        case swap(WorkoutExercise)
        /// This hurts, from the lift's ⋯: where, and the lift to do instead.
        case hurts(WorkoutExercise)
        case note(WorkoutExercise)
        /// The note pinned to the lift, opened from its line under the name.
        case pinnedNote(WorkoutExercise)
        case warmUp(WorkoutExercise)
        /// Sets…, from the lift's ⋯: style, warm-up, superset and added weight.
        case sets(WorkoutExercise)
        /// Why this weight, from the lift's ⋯: the parts to show.
        case why(WorkoutExercise, [WhyThisWeight.Part])
        /// How to do it, from the lift's ⋯: its cues from expert coaches.
        case howTo(CatalogExercise)
        /// Superset with… on a lift on its own; Edit superset on one in a superset.
        case superset(WorkoutExercise)
        case link(WorkoutLink)
        /// Reps left after an attempt on max day, which picks the next.
        case left(WorkoutSet)
        case picker
        case rest

        var id: String {
            switch self {
            case .history(let exercise): "history-\(exercise.id)"
            case .swap(let exercise): "swap-\(exercise.id)"
            case .hurts(let exercise): "hurts-\(exercise.id)"
            case .note(let exercise): "note-\(exercise.id)"
            case .pinnedNote(let exercise): "pinned-note-\(exercise.id)"
            case .warmUp(let exercise): "warm-up-\(exercise.id)"
            case .sets(let exercise): "sets-\(exercise.id)"
            case .why(let exercise, _): "why-\(exercise.id)"
            case .howTo(let exercise): "how-to-\(exercise.id)"
            case .superset(let exercise): "superset-\(exercise.id)"
            case .link(let link): "link-\(link.hashValue)"
            case .left(let set): "left-\(set.id)"
            case .picker: "picker"
            case .rest: "rest"
            }
        }
    }

    var log: WorkoutLog { WorkoutLog(context: context) }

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

    /// Finish straight away when every set is logged with its RPE; otherwise
    /// say what's left first. With no working set logged there's nothing to
    /// save, so offer to discard.
    func askToFinish() {
        // The guide's next page is Workout complete.
        if let practice { return practice.onNext() }
        // A number typed and not yet logged is still the set's.
        putKeypadAway()
        let progress = WorkoutProgress(workout)
        if !WorkoutLog.hasWorkingSet(in: workout) {
            confirmingDiscard = true
        } else if progress.loggedCount < progress.totalCount {
            confirmingFinish = true
        } else if !setsWithoutRPE.isEmpty {
            confirmingRPE = true
        } else {
            finish()
        }
    }

    /// Logged sets that take an RPE, as the effort setting asks, but have
    /// none, in workout order.
    var setsWithoutRPE: [WorkoutSet] {
        workout.orderedExercises.flatMap(\.orderedSets).filter { set in
            set.isLogged && set.rpe == nil && !isAttempt(set) && RestPolicy.asksForRPE(after: set, athlete: athlete)
        }
    }

    var rpeMessage: String {
        Self.rpeMessage(missing: setsWithoutRPE.count, effort: effort)
    }

    static func rpeMessage(missing: Int, effort: EffortScale = .rpe) -> String {
        let title = effort == .rpe ? effort.title : effort.title.lowercased()
        guard missing != 1 else {
            return String(localized: "1 set has no \(title). Adding it lets next time's weights match how today felt.")
        }
        return String(
            localized: "\(missing) sets have no \(title). Adding them lets next time's weights match how today felt.")
    }

    /// Opens the first set without an RPE on its lift, with the RPE keys up;
    /// each answer opens the next, until every set has one or the keypad is put away.
    func addMissingRPE() {
        guard let set = setsWithoutRPE.first else {
            ratingMissing = false
            return
        }
        open = set.exercise?.id
        type(set, .rpe)
        ratingMissing = true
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
            let markAt = workout.restEndsAt?.addingTimeInterval(-mark)
            let active = UIApplication.shared.applicationState == .active
            if mark > 0, RestPolicy.cuesInApp(endedAt: markAt, active: active) { restCountTick += 1 }
        }
        resting = false
        // Out of the app at the end, the notification sounded it: no second
        // chime, and no late tap on the way back in.
        if RestPolicy.cuesInApp(
            endedAt: workout.restEndsAt, active: UIApplication.shared.applicationState == .active)
        {
            restOverTick += 1
            announceRestOver()
        }
        let over = Date.now
        restOverAt = over
        try? await Task.sleep(for: .seconds(RestDock.overLimit))
        if !Task.isCancelled, restOverAt == over { restOverAt = nil }
    }

    /// VoiceOver says rest is over and names the next set, since the chime
    /// and the tap don't say what comes next.
    func announceRestOver() {
        let line =
            WorkoutProgress(workout).current.map { String(localized: "Rest over. Next: \(upNextLine($0))") }
            ?? String(localized: "Rest over")
        AccessibilityNotification.Announcement(line).post()
    }

    @ViewBuilder
    func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .history(let exercise):
            LiftHistorySheet(exercise: exercise, links: links)
        case .swap(let exercise):
            SwapSheet(exercise: exercise, plan: exercise.slotKey == nil ? nil : plan) { choice, fromNowOn in
                swap(exercise, to: choice, fromNowOn: fromNowOn)
            }
            .practiceSpot(.swapSheet)
            .guideCardInSheet()
        case .hurts(let exercise):
            SoreSheet(exercise: exercise) { hold(exercise, $0) }
        case .link(let link):
            links.content(link) { entry in savedFromNowOn(entry) }
        case .superset(let exercise):
            supersetSheet(exercise)
        case .note(let exercise):
            noteSheet(exercise, editingPin: false)
        case .pinnedNote(let exercise):
            noteSheet(exercise, editingPin: true)
        case .warmUp(let exercise):
            WarmUpSheet(
                exercise: exercise,
                canAdd: {
                    !log.warmUpsToAdd(for: exercise, calibrating: calibrating[exercise.exerciseID] != nil).isEmpty
                },
                onChange: { on in Motion.animate(.layout) { log.setWarmUps(exercise, on: on) } }
            )
        case .sets(let exercise):
            setsSheet(exercise)
        case .why(let exercise, let parts):
            ExplainSheet(title: "Why this weight", lift: exercise, parts: parts)
        case .howTo(let exercise):
            LiftGuideSheet(
                exerciseID: exercise.id, name: exercise.name, muscles: exercise.muscles,
                helpers: exercise.helperMuscles)
        case .rest:
            RestTimerSheet(
                workout: workout,
                exercise: restExercise,
                upNext: WorkoutProgress(workout).current.map(upNext),
                plates: WorkoutProgress(workout).current.flatMap(plates(for:)),
                onAdjust: { log.adjustRest(of: workout, by: $0) },
                onPreset: { seconds in
                    log.restartRest(of: workout, seconds: seconds)
                    log.keepRest(seconds, after: WorkoutProgress(workout).lastLogged)
                },
                onSkip: { log.endRest(of: workout) }
            )
        case .left(let set):
            leftSheet(set)
        case .picker:
            ExercisePicker { exercise in
                let added = log.add(exercise, to: workout, for: athlete)
                open = added.id
            }
        }
    }
}
