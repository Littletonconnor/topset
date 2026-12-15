import Contracts
import Foundation
import Store
import SwiftUI
import Training

/// What the editor hands its review: the review itself, whose change it is,
/// when it starts, and what Discard does.
extension EditProgramScreen {
    var reviewMode: ReviewChangesScreen.Mode {
        switch subject {
        case .program(let program): .saveVersion((program.current?.number ?? 0) + 1)
        case .proposal(let proposal): .acceptEdited(drafter: proposal.authorName)
        }
    }

    /// Your edit against the program as it is; an edited draft against the
    /// program it would change, with the draft to tell whose change is whose.
    func review(of draft: PlanDraft) -> PlanReview {
        let input: (String) -> ExerciseInput? = { Catalog.exercise($0)?.input }
        switch subject {
        case .program:
            return PlanReview(from: draft.original, to: draft.plan, exercise: input)
        case .proposal(let proposal):
            let before = ProgramBook(context: context).preview(proposal).before
            return PlanReview(from: before, to: draft.plan, drafted: draft.original, exercise: input)
        }
    }

    /// "from this week" for the week you're in, else "from week 3, Monday, Dec 14".
    func starts(_ draft: PlanDraft) -> String {
        switch subject {
        case .program(let program):
            return starts(week: draft.fromWeek, on: program.calendar.map { $0.firstDate(week: draft.fromWeek) })
        case .proposal(let proposal):
            switch proposal.record?.payload {
            case .newProgram(let spec):
                let date =
                    spec.startOn.flatMap { ProgramBook.date(from: $0) } ?? ProgramCalendar.nextMonday(after: .now)
                return PlanText.starts(on: date)
            case .programChange(let change):
                let week = change.effectiveFromWeek ?? currentWeek
                let date = ProgramBook(context: context).activeProgram()?.calendar.map { $0.firstDate(week: week) }
                return starts(week: week, on: date)
            case .sessionAdjustment, nil:
                return starts(week: currentWeek, on: nil)
            }
        }
    }

    private func starts(week: Int, on date: Date?) -> String {
        week == currentWeek ? String(localized: "from this week") : PlanText.starts(week: week, on: date)
    }

    /// Your own edit: drop it. An edited draft: reject the draft.
    func discard() {
        if case .proposal(let proposal) = subject {
            ProgramBook(context: context).reject(proposal)
        }
        dismiss()
    }
}
