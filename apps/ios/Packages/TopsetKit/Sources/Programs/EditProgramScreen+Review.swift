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

    /// "from week 3, Monday, Dec 14" and "Wk 3".
    func starts(_ draft: PlanDraft) -> (long: String, short: String) {
        switch subject {
        case .program(let program):
            let week = draft.fromWeek
            let date = program.calendar.map { $0.date(week: week, weekday: .mon) }
            return (PlanText.starts(week: week, on: date), "Wk \(week)")
        case .proposal(let proposal):
            switch proposal.record?.payload {
            case .newProgram(let spec):
                let date =
                    spec.startOn.flatMap { ProgramBook.date(from: $0) } ?? ProgramCalendar.nextMonday(after: .now)
                return (PlanText.starts(on: date), date.formatted(.dateTime.month(.abbreviated).day()))
            case .programChange(let change):
                let week = change.effectiveFromWeek ?? currentWeek
                let date = ProgramBook(context: context).activeProgram()?.calendar.map {
                    $0.date(week: week, weekday: .mon)
                }
                return (PlanText.starts(week: week, on: date), "Wk \(week)")
            case .sessionAdjustment, nil:
                return (PlanText.starts(week: currentWeek, on: nil), "Wk \(currentWeek)")
            }
        }
    }

    /// Your own edit: drop it. An edited draft: reject the draft.
    func discard() {
        if case .proposal(let proposal) = subject {
            ProgramBook(context: context).reject(proposal)
        }
        dismiss()
    }
}
