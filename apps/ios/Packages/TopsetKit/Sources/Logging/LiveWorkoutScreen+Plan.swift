import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Changes from the live workout that reach the program: swap or remove a
/// lift from now on, edit its sets from now on, and your AI's change to
/// today. Each saves the next version at once, with Undo in a toast; today's
/// sets change in the table as before. Nothing here needs an AI.
extension LiveWorkoutScreen {
    /// Reads which program day this is. On appear, after a change from now on
    /// and after a sheet that reaches the program; never per set, so logging
    /// stays inside its budget.
    func loadPlan() {
        let book = ProgramBook(context: context)
        plan = book.plan(of: workout)
        percentWeeks = plan.map { book.percentWeeks(in: $0) } ?? [:]
        hasAI = Profile(context: context).hasConnection
    }

    /// A lift from the program can leave it, while another stays in the day.
    func canRemoveFromProgram(_ exercise: WorkoutExercise) -> Bool {
        guard let plan, let slotKey = exercise.slotKey else { return false }
        return plan.canRemoveSlot && plan.slotKeys.contains(slotKey)
    }

    /// Swaps today and, when asked, the program's slot from now on.
    func swap(_ exercise: WorkoutExercise, to choice: CatalogExercise, for howLong: HowLong) {
        let fromNowOn = howLong == .fromNowOn
        let wasOpen = exercise.id == open
        let slotKey = exercise.slotKey
        // For today alone and before a set of it: someone else was on it, most likely.
        let wasTaken = !fromNowOn && practice == nil && TakenLiftNotice.canBeTaken(exercise)
        let taken = exercise.exerciseID
        guard let added = log.swap(exercise, for: choice, athlete: athlete) else { return }
        if wasTaken { TakenLifts.note(taken) }
        if wasOpen { open = added.id }
        guard fromNowOn, let plan, let slotKey else { return }
        let book = ProgramBook(context: context)
        let startingLb = ExerciseStatsQuery.stats(for: choice.id, in: context)?.nextLoadLb
        let reps = book.prescription(slotKey, in: plan)?.reps
        let change = ProgramBook.swap(slotKey, to: choice, reps: reps, startingLb: startingLb)
        if let entry = book.saveFromNowOn([change], plan: plan) {
            savedFromNowOn(entry)
        }
    }

    /// Removes the lift today and takes its slot out of the program from now on.
    func removeFromProgram(_ exercise: WorkoutExercise) {
        guard let plan, let slotKey = exercise.slotKey else { return }
        remove(exercise)
        if let entry = ProgramBook(context: context).saveFromNowOn([.removeExercise(slotKey: slotKey)], plan: plan) {
            savedFromNowOn(entry)
        }
    }

    /// "Saved as version 4" with Undo, which puts the program back as it was.
    func savedFromNowOn(_ entry: ChangeEntry) {
        loadPlan()
        let version = entry.afterVersion.map { String(localized: "Saved as version \($0)") }
        toast = .undo(version ?? String(localized: "Saved to your program")) { [context] in
            ProgramBook(context: context).undo(entry)
            loadPlan()
        }
    }

    /// What Remove says: what goes with the lift, and how far the program reaches.
    func removeMessage(_ exercise: WorkoutExercise) -> String {
        let logged = exercise.sets.count(where: \.isLogged)
        let sets: String =
            switch logged {
            case 0: ""
            case 1: String(localized: "The logged set goes with it. ")
            default: String(localized: "\(logged) logged sets go with it. ")
            }
        guard canRemoveFromProgram(exercise), let plan else {
            return sets + String(localized: "Your program stays the same.")
        }
        return sets + String(localized: "Remove it from the program too, and it's gone from \(plan.fromNowOnInline).")
    }
}

extension LiveWorkoutScreen.Sheet {
    /// The sheets that can change the program (`.link`: Ask your AI, Change
    /// from now on, Review): the plan is read again once one closes, never
    /// after a set. The plan reads only the workout's program, day and date,
    /// which no other sheet changes; Swap from now on reloads it itself.
    var reachesProgram: Bool {
        if case .link = self { true } else { false }
    }
}
