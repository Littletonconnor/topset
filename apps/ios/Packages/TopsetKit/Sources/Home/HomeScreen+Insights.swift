import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What the lifter's taps on an AI's insight do. Each writes to the phone at
/// once; the server hears it through the outbox and holds every AI to it.
extension HomeScreen {
    var handlers: InsightHandlers {
        InsightHandlers(
            open: { insight in
                board.opened(insight, acted: false)
                sheet = .insight(insight)
            },
            act: { insight, action in perform(action, from: insight) },
            answer: { insight, answer in board.answer(insight, with: answer) },
            seen: { insight in board.markSeen(insight) },
            notNow: { insight in board.notNow(insight) },
            pin: { insight, pinned in pin(insight, pinned) },
            showLess: { insight in
                board.showLess(insight)
                unpinFromLayout(insight)
            },
            dismiss: { insight in clear(insight) },
            connectAI: { onRoute(.connectAI) },
            canAsk: { insight in author(of: insight)?.client.askURL(prompt: "") != nil },
            ask: { insight in ask(about: insight) },
            openDay: { exerciseID, day in onRoute(.exerciseDay(id: exerciseID, day: day)) })
    }

    /// Opens what the action row names. Track this goal sets the goal right here.
    func perform(_ action: InsightActionRecord, from insight: HomeInsight) {
        board.opened(insight, acted: true)
        switch action.kind {
        case "review_proposal": if let id = action.proposalID { onRoute(.review(proposalID: id)) }
        case "open_exercise": if let id = action.exerciseID { onRoute(.exercise(id: id)) }
        case "read_report": if let id = action.reportID { onRoute(.report(id: id)) }
        case "open_history": onRoute(.history)
        case "track_goal": if let goal = action.goal { track(goal) }
        default: ask(about: insight)
        }
    }

    /// A lift's goal joins the running program's, where the lifter can change it; any other is kept as it is.
    private func track(_ goal: LifterGoalRecord.Target) {
        guard let program = activeProgram, let plan = program.current?.plan, let id = goal.exerciseID,
            CheckInBuilder.mainLifts(plan).contains(where: { $0.id == id })
        else {
            board.addGoal(goal)
            return
        }
        ProgramBook(context: context).setGoal(
            GoalSet(loadLb: goal.loadLb, reps: goal.reps ?? 1), exerciseID: id, for: program)
    }

    /// The connection that wrote the finding, while it's still connected.
    private func author(of insight: HomeInsight) -> AIConnection? {
        guard let record = insight.record else { return nil }
        return connections.first { $0.id == record.connectionID.rawValue }
    }

    /// Ask the author why, in its own app, with the finding prefilled.
    private func ask(about insight: HomeInsight) {
        guard let record = insight.record else { return }
        let connection = author(of: insight)
        let prompt =
            "About the Topset finding on my Today tab, \u{201C}\(record.headline)\u{201D}: why, and what should I do?"
        if let url = connection?.client.askURL(prompt: prompt) {
            openURL(url)
        } else {
            onRoute(.connectAI)
        }
    }

    /// Pinning moves the finding out of the news into Pinned.
    private func pin(_ insight: HomeInsight, _ pinned: Bool) {
        board.setPinned(insight, pinned)
        guard let id = InsightID(rawValue: insight.id) else { return }
        if pinned {
            edit(items + [.insight(id: "pin-\(insight.id)", insightID: id)])
        } else {
            unpinFromLayout(insight)
        }
    }

    /// Takes a finding off Home at once, with Undo while the toast shows. It is
    /// dismissed for good, its topic blocked for every AI, when the toast goes.
    func clear(_ insight: HomeInsight) {
        let earlier = clearing.clear(insight.id)
        if let earlier { dismiss(id: earlier) }
        Motion.animate(.layout) { sortInsights() }
        toast = .undo(String(localized: "Finding cleared")) { undoClearing() }
    }

    /// Dismisses the finding the toast still holds.
    func commitClearing() {
        if let id = clearing.take() { dismiss(id: id) }
    }

    private func dismiss(id: String) {
        guard let insight = insights.first(where: { $0.id == id }) else { return }
        board.dismiss(insight)
        unpinFromLayout(insight)
    }

    private func undoClearing() {
        clearing.undo()
        Motion.animate(.layout) { sortInsights() }
    }

    func unpinFromLayout(_ insight: HomeInsight) {
        let kept = items.filter { item in
            if case .insight(_, let id) = item { return id.rawValue != insight.id }
            return true
        }
        if kept != items { edit(kept) }
    }

    @ViewBuilder
    func content(for sheet: HomeSheet) -> some View {
        switch sheet {
        case .editPinned:
            EditPinnedSheet(data: data, items: items, insights: pinned) { next in edit(next) }
        case .aiSettings:
            AIOnHomeScreen {
                self.sheet = nil
                onRoute(.connectAI)
            }
        case .missed(let missed):
            MissedDaySheet(missed: missed) { fix(missed, $0) }
        case .legs(let legs):
            LegsAfterRunSheet(legs: legs) { fix(legs, $0) }
        case .lighterWeek(let offer):
            LighterWeekSheet(offer: offer) { take in answer(offer, take: take) }
        case .insight(let insight):
            InsightDetailScreen(insight: insight, handlers: handlers)
        }
    }
}
