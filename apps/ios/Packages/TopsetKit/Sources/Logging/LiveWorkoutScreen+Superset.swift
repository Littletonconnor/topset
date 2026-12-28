import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Supersets on the live workout: make one from a lift's ⋯, edit it, add or
/// take off rounds, move it as one, ungroup it with Undo, and drag lifts in
/// and out. "From now on" saves the superset to the program, with Undo.
extension LiveWorkoutScreen {
    /// Lifts that can join a superset with `lifts`: on their own, nothing logged yet.
    func supersetCandidates(for lifts: [WorkoutExercise]) -> [WorkoutExercise] {
        let chosen = Set(lifts.map(\.id))
        return workout.orderedExercises.filter { lift in
            !chosen.contains(lift.id) && lift.superset == nil && !lift.sets.contains(where: \.isLogged)
        }
    }

    /// What the ⋯ on a superset's own row does.
    func supersetActions(_ first: WorkoutExercise) -> SupersetMenu.Actions {
        SupersetMenu.Actions(
            liftCount: first.supersetLifts.count,
            edit: { sheet = .superset(first) },
            addRound: {
                log.addRound(first)
                open = first.id
            },
            removeRound: { log.removeLastRound(first) },
            move: { offset in Motion.animate(.layout) { log.move(first, by: offset) } },
            ungroup: { ungroup(first, for: .once) },
            remove: { removingSuperset = first }
        )
    }

    /// What the ⋯ on one lift inside a superset does.
    func liftActions(_ lift: WorkoutExercise) -> SupersetLiftMenu.Actions {
        SupersetLiftMenu.Actions(
            history: { sheet = .history(lift) },
            swap: { sheet = .swap(lift) },
            hurts: { sheet = .hurts(lift) },
            note: { sheet = .note(lift) },
            addsWeight: { adds in Motion.animate(.layout) { log.setAddsWeight(adds, on: lift) } },
            moveInside: { offset in Motion.animate(.layout) { log.moveInSuperset(lift, by: offset) } },
            takeOut: { Motion.animate(.layout) { log.takeOutOfSuperset(lift) } },
            remove: { removing = lift }
        )
    }

    /// Superset with… on a lift on its own, or Edit superset on one.
    func supersetSheet(_ lift: WorkoutExercise) -> some View {
        let editing = lift.superset != nil
        let candidates = supersetCandidates(for: [lift])
        let partner = candidates.first { $0.position > lift.position } ?? candidates.first
        let lifts = editing ? lift.supersetLifts : [lift] + (partner.map { [$0] } ?? [])
        let rest = lift.supersetRestSeconds ?? lifts.last.map { RestPolicy.usualSeconds(after: $0, athlete: athlete) }
        return SupersetSheet(
            lifts: lifts.map(Self.sheetLift),
            isEditing: editing,
            candidates: supersetCandidates(for: lifts).map(Self.sheetLift),
            restSeconds: rest ?? RestSetting.current.accessory,
            canReachProgram: plan != nil && lift.slotKey.map { plan?.slotKeys.contains($0) ?? false } == true,
            restText: { PlanText.rest($0) },
            allExercises: { add in
                ExercisePicker { exercise in add(Self.sheetLift(log.add(exercise, to: workout, for: athlete))) }
            },
            onDone: { choice in
                arrange(choice, was: editing ? lift.supersetLifts : [], ownRest: lift.supersetRestSeconds)
            },
            onUngroup: { ungroup(lift, for: $0) }
        )
    }

    /// A lift as the superset sheet shows it.
    static func sheetLift(_ lift: WorkoutExercise) -> SupersetSheet<ExercisePicker>.Lift {
        .init(id: lift.id, exerciseID: lift.exerciseID, name: lift.name, detail: lift.planText)
    }

    /// Done on the sheet: today's superset, and the program's from now on.
    private func arrange(
        _ choice: SupersetSheet<ExercisePicker>.Choice, was previous: [WorkoutExercise], ownRest: Int?
    ) {
        let chosen = choice.lifts.compactMap { picked in workout.exercises.first { $0.id == picked.id } }
        let openHere = open == nil || chosen.contains { $0.id == open } || previous.contains { $0.id == open }
        let usual = chosen.last.map { RestPolicy.usualSeconds(after: $0, athlete: athlete) }
        let rest = RestSetting.own(choice.restSeconds, was: ownRest, usual: usual ?? choice.restSeconds)
        Motion.animate(.layout) {
            _ = log.arrangeSuperset(chosen, restSeconds: rest)
        }
        if openHere { open = WorkoutProgress(workout).opening ?? chosen.first?.id }
        guard choice.howLong == .fromNowOn, let plan,
            let changes = supersetChanges(chosen, previous: previous, rest: rest, plan: plan),
            let entry = ProgramBook(context: context).saveFromNowOn(changes, plan: plan)
        else { return }
        savedFromNowOn(entry)
    }

    /// Back to separate lifts, with Undo; from now on, the program's too.
    func ungroup(_ lift: WorkoutExercise, for howLong: HowLong) {
        let undo = Motion.animate(.layout) { log.ungroup(lift) }
        if howLong == .fromNowOn, let plan,
            let changes = supersetChanges([], previous: undo.lifts, rest: nil, plan: plan),
            let entry = ProgramBook(context: context).saveFromNowOn(changes, plan: plan)
        {
            savedFromNowOn(entry)
            return
        }
        toast = .undo(String(localized: "Ungrouped. Logged sets stay.")) { [log] in
            log.arrangeSuperset(undo.lifts, restSeconds: undo.restSeconds)
        }
    }

    func removeSuperset(_ lift: WorkoutExercise) {
        let wasOpen = lift.supersetLifts.contains { $0.id == open }
        log.removeSuperset(lift)
        if wasOpen { open = WorkoutProgress(workout).opening }
    }

    /// A lift or superset dragged in the strip, put before `target` (nil: the end).
    func moveRow(_ id: WorkoutExercise.ID, before target: WorkoutExercise?) {
        guard let lift = workout.exercises.first(where: { $0.id == id }) else { return }
        Motion.animate(.layout) { log.place(lift, before: target, wholeSuperset: true) }
    }

    /// The program's edits for a superset from now on: its slots side by
    /// side under one letter, the last one resting for the round, and any
    /// slot that left it on its own again. Nil when a lift isn't in the plan.
    func supersetChanges(
        _ lifts: [WorkoutExercise], previous: [WorkoutExercise], rest: Int?, plan: WorkoutPlan
    ) -> [ChangeOp]? {
        let keys = lifts.compactMap(\.slotKey)
        guard keys.count == lifts.count, keys.allSatisfy(plan.slotKeys.contains) else { return nil }
        let book = ProgramBook(context: context)
        var changes: [ChangeOp] = []
        if !keys.isEmpty {
            let others = plan.slotKeys.filter { !keys.contains($0) }
            let used = Set(others.compactMap { book.prescription($0, in: plan)?.superset })
            let letter = SupersetOrder.letters.first { !used.contains($0) } ?? "Z"
            let before = plan.slotKeys.prefix { !keys.contains($0) }.count
            var order = others
            order.insert(contentsOf: keys, at: min(before, order.count))
            if order != plan.slotKeys { changes.append(.reorder(dayKey: plan.dayKey, slotKeys: order)) }
            for (index, key) in keys.enumerated() {
                var patch = PrescriptionPatch()
                patch.superset = .some(letter)
                if index == keys.count - 1, let rest { patch.restSeconds = .some(rest) }
                changes.append(.updatePrescription(slotKey: key, set: patch))
            }
        }
        for lift in previous where !lifts.contains(where: { $0.id == lift.id }) {
            guard let key = lift.slotKey, plan.slotKeys.contains(key) else { continue }
            var patch = PrescriptionPatch()
            patch.superset = .some(nil)
            changes.append(.updatePrescription(slotKey: key, set: patch))
        }
        return changes.isEmpty ? nil : changes
    }
}
