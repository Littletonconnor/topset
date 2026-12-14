import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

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
        case "track_goal": if let goal = action.goal { board.addGoal(goal) }
        default: ask(about: insight)
        }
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
            "About the Topset finding on my Home, \u{201C}\(record.headline)\u{201D}: why, and what should I do?"
        if let url = connection?.client.askURL(prompt: prompt) {
            openURL(url)
        } else {
            onRoute(.connectAI)
        }
    }

    /// Pinning moves the insight out of the stack into the lifter's widgets.
    private func pin(_ insight: HomeInsight, _ pinned: Bool) {
        board.setPinned(insight, pinned)
        guard let id = InsightID(rawValue: insight.id) else { return }
        if pinned {
            edit(items + [.insight(id: "pin-\(insight.id)", size: .medium, insightID: id)])
        } else {
            unpinFromLayout(insight)
        }
    }

    /// Takes a finding off Home at once, with Undo for four seconds. It is
    /// dismissed for good, its topic blocked for every AI, when the toast goes.
    func clear(_ insight: HomeInsight) {
        let earlier = clearing.clear(insight.id)
        if let earlier { dismiss(id: earlier) }
        Motion.animate(.layout) { sortInsights() }
        toast = UndoToast.Message(
            text: String(localized: "Finding cleared"),
            redo: { undoClearing() },
            actionTitle: String(localized: "Undo"))
    }

    /// "Finding cleared" with Undo, for four seconds after a clear.
    @ViewBuilder
    var toastView: some View {
        if let toast {
            UndoToast(message: toast) {
                commitClearing()
                self.toast = nil
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
            .motionTransition(.slide(.bottom))
        }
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
            if case .insight(_, _, let id) = item { return id.rawValue != insight.id }
            return true
        }
        if kept != items { edit(kept) }
    }

    @ViewBuilder
    func content(for sheet: HomeSheet) -> some View {
        switch sheet {
        case .gallery:
            WidgetGallery(
                data: data, present: Set(items.flatMap(HomeStarter.widgetTypes)),
                hasAIStack: items.contains(where: Self.isAIStack)
            ) { item in
                // This week and Calendar draw the same days, so adding one replaces the other.
                let twin = HomeStarter.widgetTypes(item).first.flatMap(HomeStarter.twin)
                let kept = items.filter { record in twin.map { HomeStarter.widgetTypes(record) != [$0] } ?? true }
                edit(Self.isAIStack(item) ? [item] + kept : kept + [item])
            } onRemove: { type in
                edit(items.filter { HomeStarter.widgetTypes($0) != [type] })
            }
        case .goal:
            GoalSheet(lifts: data.lifts.values.sorted { $0.name < $1.name }) { target in
                let goal = board.addGoal(target)
                guard let id = LifterGoalID(rawValue: goal.id) else { return }
                let present = items.contains { HomeStarter.widgetTypes($0).contains(.goal) }
                if !present {
                    edit(
                        items + [
                            .widget(id: "goal-\(ULID.make())", size: .small, widget: .init(type: .goal, goalID: id))
                        ])
                }
            }
        case .aiSettings:
            AIOnHomeScreen(
                cadences: layouts.first?.cadences ?? HomeLayoutRecord.Cadence.defaults,
                onSet: { cadence, on in board.set(cadence, on: on) },
                onConnect: {
                    self.sheet = nil
                    onRoute(.connectAI)
                })
        case .insight(let insight):
            InsightDetailScreen(insight: insight, handlers: handlers)
        }
    }
}
