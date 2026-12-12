import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// What the review screen says about one AI draft: its title, the line
/// under it, the three figures, the plan review, and the words on its
/// buttons. Worked out once per render from the draft and the plans.
struct DraftReview {
    let title: String
    let subtitle: String?
    let when: String
    let review: PlanReview?
    let summary: [ReviewSummary.Cell]?
    /// The change no longer applies to the program as it is.
    let isStale: Bool
    let acceptTitle: String
    let footer: String
    let clearNote: String
    let freshPrompt: String

    /// - Parameters:
    ///   - before: the program the change applies to; nil for a new program.
    ///   - after: the plan the draft makes; nil when it no longer applies.
    ///   - running: the program running now, to compare a new program with.
    init(proposal: Proposal, record: ProposalRecord, before: ProgramSpec?, after: ProgramSpec?, running: ProgramSpec?) {
        let input: (String) -> ExerciseInput? = { Catalog.exercise($0)?.input }
        let time = proposal.createdAt.formatted(.relative(presentation: .named, unitsStyle: .wide))
        freshPrompt = Self.prompt(record.title)
        switch record.payload {
        case .newProgram(let spec):
            let start = spec.startOn.flatMap { ProgramBook.date(from: $0) } ?? ProgramCalendar.nextMonday(after: .now)
            let day = start.formatted(.dateTime.month(.abbreviated).day())
            title = spec.name
            when = "New program · \(time)"
            subtitle =
                "\(PlanText.starts(on: start).prefix(1).uppercased())\(PlanText.starts(on: start).dropFirst()). "
                + "\(spec.weeks) weeks, \(spec.days.count) days a week."
            review = after.map { PlanReview(from: running, to: $0, exercise: input) }
            summary = [
                ReviewSummary.Cell("Weeks", value: "\(spec.weeks)"),
                ReviewSummary.Cell("Days a week", value: "\(spec.days.count)"),
                ReviewSummary.Cell("Starts", value: day),
            ]
            isStale = false
            acceptTitle = "Accept · starts \(day)"
            footer =
                running == nil ? "Undo it from the change log." : "Your current program keeps running until then."
        case .programChange(let change):
            let review = after.map { PlanReview(from: before, to: $0, exercise: input) }
            title = record.title
            when = "Suggested \(time)"
            let week = change.effectiveFromWeek ?? 1
            subtitle = before.map { "Changes \($0.name) from week \(week)." }
            self.review = review
            summary = review.map { review in
                let touched = review.days.count
                let total = after?.days.count ?? touched
                return [
                    ReviewSummary.Cell("Changes", value: "\(review.changeCount)"),
                    review.setsBefore == review.setsAfter
                        ? ReviewSummary.Cell("Sets a week", value: "\(review.setsAfter)")
                        : ReviewSummary.Cell(
                            "Sets a week", value: "\(review.setsAfter)", before: "\(review.setsBefore)"),
                    ReviewSummary.Cell("Days", value: "\(touched) of \(total)"),
                ]
            }
            isStale = after == nil || proposal.status == .stale
            acceptTitle = "Accept"
            footer =
                isStale
                ? "Opens \(proposal.authorName) with a message about this draft."
                : "Undo either choice from the change log."
        case .sessionAdjustment(let adjustment):
            title = record.title
            when = "Changed today’s workout · \(time)"
            subtitle = "One workout only · \(Self.day(adjustment.date))"
            review = nil
            summary = nil
            isStale = false
            acceptTitle = "Accept"
            footer = "Undo either choice from the change log."
        }
        clearNote = Self.clear(review)
    }

    /// "Thu, Dec 11" for a local date, or the date as sent if it can't be read.
    static func day(_ localDate: String) -> String {
        ProgramBook.date(from: localDate)?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            ?? localDate
    }

    /// What to ask the AI when its draft no longer fits.
    static func prompt(_ title: String) -> String {
        "My Topset program changed after you drafted “\(title)”. Read my current program and send a fresh version."
    }

    /// "Topset checked it: nothing new to look at. Back was already above range."
    static func clear(_ review: PlanReview?) -> String {
        let over = review?.alreadyOver().map(\.name) ?? []
        guard !over.isEmpty else { return "Topset checked it: nothing new to look at." }
        let verb = over.count == 1 ? "was" : "were"
        return
            "Topset checked it: nothing new to look at. \(ListFormatter.localizedString(byJoining: over)) \(verb) already above range."
    }
}
