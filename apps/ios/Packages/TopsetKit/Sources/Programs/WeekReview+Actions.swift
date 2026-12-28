import Contracts
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What a finished week's suggestion, goals and muscles do when tapped: each
/// writes to the phone at once, says what changed, and can be undone.
extension WeekReview {
    /// Does what the suggestion offers; a goal opens its sheet and is answered once saved.
    func take(_ item: CheckInHighlight) {
        let book = ProgramBook(context: context)
        switch item.action {
        case .goalHelp, .raiseGoal:
            guard let goal = goals?.goals.first(where: { $0.exerciseID == item.exerciseId }) else { return }
            suggested = projected(item.exerciseId) ?? goal.offer?.choices.challenging
            answering = true
            editing = goal
        case .changeSets:
            guard let group = item.group, let from = item.from else { return }
            changeSets(group, from: from, by: CheckInText.setChange(item), tookSuggestion: true)
        case .lighterWeek:
            guard !book.lighterWeek(in: program).isEmpty else { return }
            finish(String(localized: "Next week runs lighter"), nil, tookSuggestion: true)
        case .addWeek:
            guard let entry = book.addWeek(to: program) else { return }
            finish(String(localized: "\(program.name) runs a week longer"), entry, tookSuggestion: true)
        case nil:
            break
        }
    }

    /// Where a lift's goal ends at the lift's own pace.
    func projected(_ exerciseID: String?) -> GoalSet? {
        review?.goals.first { $0.exerciseID == exerciseID }?.progress?.projected
    }

    func save(_ set: GoalSet, for goal: ProgramGoal) {
        ProgramBook(context: context).setGoal(set, exerciseID: goal.exerciseID, for: program)
        if answering { answer(true) }
        editing = nil
        Task { await load() }
    }

    func goalSheetClosed() {
        answering = false
        suggested = nil
    }

    func changeSets(_ group: MuscleGroup, from sets: Double, by change: Int, tookSuggestion: Bool) {
        guard change != 0, let entry = ProgramBook(context: context).changeSets(group, by: change, in: program)
        else { return }
        let after = HouseText.sets(sets + Double(change))
        finish(
            String(localized: "\(PlanReview.name(group)): \(after) sets a week from next week"), entry,
            tookSuggestion: tookSuggestion)
        Task { await load() }
    }

    func undo(_ entry: ChangeEntry, tookSuggestion: Bool) {
        ProgramBook(context: context).undo(entry)
        done = nil
        if tookSuggestion { answer(false) }
        Task { await load() }
    }

    /// The suggestion taken or put away: it leaves the page and Today, and stays gone.
    func answer(_ answered: Bool) {
        guard let review else { return }
        CheckInBuilder.setAnswered(answered, on: review)
        if answered { self.review?.suggestion = nil }
    }

    private func finish(_ text: String, _ entry: ChangeEntry?, tookSuggestion: Bool) {
        done = Done(text: text, entry: entry, tookSuggestion: tookSuggestion)
        if tookSuggestion { answer(true) }
    }

    /// The coach's page closed: the week shows what was answered at once.
    func closeCoach() {
        coaching = nil
        Task { await load() }
    }

    func undo(_ taken: CoachMemory.Taken) {
        ProgramBook(context: context).undo(taken)
        fixTaken = nil
        Task { await load() }
    }

    /// The week again after a change, worked out off the main actor.
    func load() async {
        let container = context.container
        let id = program.id
        fixTaken = ProgramBook(context: context).fixTaken(programID: id, week: week)
        if let fresh = await CheckInBuilder.build(in: container, programID: id, week: week, at: .now) {
            review = fresh
        }
        goals = await CheckInBuilder.goals(in: container, programID: id, at: .now)
    }
}
