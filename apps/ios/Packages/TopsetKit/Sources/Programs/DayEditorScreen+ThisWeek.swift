import Contracts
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

    /// "Skipped Lateral Raise" for each change this week, oldest first.
    var weekChanges: [String]? {
        guard let thisWeek, let day = programDay, let week = thisWeek.calendar?.week(of: .now) else { return nil }
        return thisWeek.overrides(week: week, dayKey: dayKey).map { ProgramBook.summary(of: $0.changes, in: day) }
    }

    func changeThisWeek(_ changes: [AdjustOp]) {
        guard let thisWeek, let context = thisWeek.modelContext, let day = programDay else { return }
        withAnimation { _ = ProgramBook(context: context).changeThisWeek(changes, day: day, in: thisWeek) }
    }
}
