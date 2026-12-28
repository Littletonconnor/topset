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
    ///   - running: the program running now, which keeps going until a new one starts.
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
            // The three figures say the length, days and start, so no line repeats them.
            let phases = spec.phases
            subtitle = phases.isEmpty ? nil : String(localized: "\(phases.count) phases")
            // A new program stands on its own: its weekly sets have no before.
            review = after.map { PlanReview(from: nil, to: $0, exercise: input) }
            summary = [
                ReviewSummary.Cell(
                    "Weeks", value: "\(phases.isEmpty ? spec.weeks : phases.reduce(0) { $0 + $1.weeks })"),
                ReviewSummary.Cell("Days a week", value: Self.daysAWeek(phases) ?? "\(spec.days.count)"),
                ReviewSummary.Cell("Starts", value: day),
            ]
            isStale = false
            acceptTitle = "Accept · starts \(day)"
            footer =
                running == nil || Calendar.current.isDateInToday(start) || start < .now
                ? "Undo it from the change log." : "Your current program keeps running until then."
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

    /// "4", or "3–4" when the phases differ; nil for a program with one.
    static func daysAWeek(_ phases: [PlanPhase]) -> String? {
        let counts = phases.map(\.days.count)
        guard let least = counts.min(), let most = counts.max() else { return nil }
        return least == most ? "\(least)" : "\(least)–\(most)"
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

    /// "No new warnings. Back was already above range."
    static func clear(_ review: PlanReview?) -> String {
        let over = review?.alreadyOver().map(\.name) ?? []
        guard !over.isEmpty else { return "No new warnings." }
        let verb = over.count == 1 ? "was" : "were"
        return
            "No new warnings. \(ListFormatter.localizedString(byJoining: over)) \(verb) already above range."
    }
}
