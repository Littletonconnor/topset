import Contracts
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// What a week's fix and its suggestion do when tapped: each writes to the
/// phone at once, says what changed, and can be undone.
extension WeekPage {
    /// Makes the coach's change; an earlier bedtime then asks iOS about its reminder.
    func take(_ advice: CoachAdvice) {
        guard !isTaking else { return }
        isTaking = true
        Task {
            let book = ProgramBook(context: context)
            switch await book.takeAndRemind(advice, from: review, permissions: permissions) {
            case .taken: fixTrouble = nil
            case .muted: fixTrouble = .muted
            case .outdated: fixTrouble = .outdated
            }
            await reload()
            isTaking = false
        }
    }

    /// Does what the suggestion offers; a goal opens its sheet and is answered once saved.
    func take(_ item: CheckInHighlight) {
        guard let program else { return }
        let book = ProgramBook(context: context)
        switch item.action {
        case .goalHelp, .raiseGoal:
            guard let goal = goals?.goals.first(where: { $0.exerciseID == item.exerciseId }) else { return }
            suggested = projected(item.exerciseId) ?? goal.offer?.choices.challenging
            editing = goal
        case .changeSets:
            let change = CheckInText.setChange(item)
            guard let group = item.group, let from = item.from,
                let entry = book.changeSets(group, by: change, in: program)
            else { return }
            finish(WeekChangeText.changed(group, to: from + Double(change)), entry)
        case .lighterWeek:
            guard !book.lighterWeek(in: program).isEmpty else { return }
            finish(String(localized: "Next week runs lighter"), nil)
        case .addWeek:
            guard let entry = book.addWeek(to: program) else { return }
            finish(String(localized: "\(program.name) runs a week longer"), entry)
        case nil:
            break
        }
    }

    /// Says yes to the week's question. A weight goal is picked on its own page.
    func take(_ change: WeekChange) {
        guard let taken = ProgramBook(context: context).take(change, from: review) else {
            fixTrouble = .outdated
            return
        }
        if case .weight = change { onWeight() } else { finish(taken) }
    }

    /// The page behind a question: its proof, and every choice.
    func open(_ change: WeekChange) {
        look = ChangeLook(change: change, version: program?.current?.number)
        looked = look
    }

    /// Not now, to whatever the page asks: it is answered, and there is nothing left to read.
    func turnDown(_ ask: Ask) {
        switch ask {
        case .advice(let advice): ProgramBook(context: context).turnDown(advice, from: review)
        case .change(let change): putAway(change)
        case .suggestion: answer(true)
        case .taken, .trouble, .done, .nothing: break
        }
        onClose()
    }

    /// The page behind a question closed: the week says what was done there, and is left alone after a no.
    func closed(_ look: ChangeLook) {
        if let taken = ProgramBook(context: context).taken(look.change, from: review, since: look.version) {
            finish(taken)
            return
        }
        Task {
            let fresh = await CheckInBuilder.build(
                in: context.container, programID: review.programID, week: review.week, at: .now)
            if fresh?.change != look.change { putAway(look.change) }
        }
    }

    private func putAway(_ change: WeekChange) {
        ProgramBook(context: context).turnDown(change, from: review)
        review.change = nil
    }

    private func finish(_ taken: WeekChange.Taken) {
        done = Done(text: taken.text, taken: taken)
        review.change = nil
        Task { await reload() }
    }

    /// Puts the program back, and the question with it.
    func undo(_ taken: WeekChange.Taken) {
        ProgramBook(context: context).undo(taken, from: review)
        done = nil
        Task { await reload() }
    }

    /// Where a lift's goal ends at the lift's own pace.
    func projected(_ exerciseID: String?) -> GoalSet? {
        review.goals.first { $0.exerciseID == exerciseID }?.progress?.projected
    }

    func save(_ set: GoalSet, for goal: ProgramGoal) {
        guard let program else { return }
        ProgramBook(context: context).setGoal(set, exerciseID: goal.exerciseID, for: program)
        editing = nil
        finish(String(localized: "\(goal.name) goal: \(CheckInText.set(set))"), nil)
        Task { await reload() }
    }

    func undo(_ entry: ChangeEntry) {
        ProgramBook(context: context).undo(entry)
        done = nil
        answer(false)
        Task { await reload() }
    }

    func undo(_ taken: CoachMemory.Taken) {
        ProgramBook(context: context).undo(taken)
        fixTaken = nil
        fixTrouble = nil
        Task { await reload() }
    }

    /// The suggestion taken or put away: it leaves the page, and stays gone.
    func answer(_ answered: Bool) {
        CheckInBuilder.setAnswered(answered, on: review)
        if answered { review.suggestion = nil }
    }

    private func finish(_ text: String, _ entry: ChangeEntry?) {
        done = Done(text: text, entry: entry)
        answer(true)
    }

    /// The week again after a change, worked out off the main actor.
    func reload() async {
        fixTaken = ProgramBook(context: context).fixTaken(programID: review.programID, week: review.week)
        if let fresh = await CheckInBuilder.build(
            in: context.container, programID: review.programID, week: review.week, at: .now)
        {
            review = fresh
            moreSets = fresh.advice.map { NextStep.days($0, in: program?.current?.plan) } ?? []
        }
        await loadGoals()
    }

    /// The goals a suggestion can change.
    func loadGoals() async {
        guard review.hasProgram else { return }
        goals = await CheckInBuilder.goals(in: context.container, programID: review.programID, at: .now)
    }
}
