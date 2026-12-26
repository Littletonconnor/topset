import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// "This week only" on a day of the running program: changes that apply to
/// this week's session and write no version.
extension DayEditorScreen {
    /// The day as the running program has it, before any unsaved edits.
    var programDay: ProgramDay? {
        thisWeek?.current?.plan.days.first { $0.dayKey == dayKey }
    }

    /// This week's number, when the exercise can change for this week only:
    /// the program is running and the exercise is in its saved plan.
    func week(containing prescription: Prescription) -> Int? {
        guard let thisWeek, let calendar = thisWeek.calendar,
            programDay?.prescriptions.contains(where: { $0.slotKey == prescription.slotKey }) == true
        else { return nil }
        let week = calendar.week(of: .now)
        return (1...calendar.weeks).contains(week) ? week : nil
    }

    /// The exercise as this week's workout opens it, so the weight a change starts from is the one on the bar.
    func opened(_ prescription: Prescription) -> Prescription {
        guard let thisWeek, let context = thisWeek.modelContext, let day = programDay,
            let week = week(containing: prescription)
        else { return prescription }
        let opening = ProgramBook(context: context).opening([day], in: thisWeek, week: week)[dayKey]
        return opening?.day.prescriptions.first { $0.slotKey == prescription.slotKey } ?? prescription
    }

    /// "Skipped Lateral Raise" for each change this week, oldest first.
    var weekChanges: [String]? {
        guard let thisWeek, let day = programDay, let week = thisWeek.calendar?.week(of: .now) else { return nil }
        let days = thisWeek.current?.plan.days ?? []
        return thisWeek.overrides(week: week, dayKey: dayKey).map {
            ProgramBook.summary(of: $0.changes, in: day, days: days)
        }
    }

    /// A swap from the plan on, or in this week's session only.
    func swap(_ request: SwapRequest, to exercise: CatalogExercise) {
        if request.thisWeekOnly {
            changeThisWeek([.swapExercise(slotKey: request.prescription.slotKey, exerciseID: exercise.id)])
        } else {
            draft.swap(request.prescription.slotKey, to: exercise)
        }
    }

    func changeThisWeek(_ changes: [AdjustOp]) {
        guard let thisWeek, let context = thisWeek.modelContext, let day = programDay else { return }
        Motion.animate(.layout) { _ = ProgramBook(context: context).changeThisWeek(changes, day: day, in: thisWeek) }
    }
}

/// The exercise a swap replaces, and whether it changes only this week's session.
struct SwapRequest: Identifiable {
    let prescription: Prescription
    let thisWeekOnly: Bool

    var id: String { "\(prescription.slotKey)/\(thisWeekOnly)" }
}
