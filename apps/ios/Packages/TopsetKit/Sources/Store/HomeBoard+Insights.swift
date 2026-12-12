import Contracts
import Foundation
import SwiftData

/// The lifter's taps on an AI's insight. Each changes Home at once and is
/// sent as an event; the server turns a dismissal or Show less into a block
/// every connected AI must respect.
extension HomeBoard {
    /// Seen once, the first time the card is on screen.
    public func markSeen(_ insight: HomeInsight, at date: Date = .now) {
        guard insight.seenAt == nil else { return }
        insight.seenAt = date
        send(.seen, on: insight, at: date)
    }

    /// The detail opened, or the action row tapped.
    public func opened(_ insight: HomeInsight, acted: Bool, at date: Date = .now) {
        send(acted ? .acted : .opened, on: insight, at: date)
    }

    /// Out of the stack until tomorrow, on this phone. The AI hears nothing it must obey.
    public func notNow(_ insight: HomeInsight, at date: Date = .now) {
        insight.hiddenUntil = Calendar.current.startOfDay(for: date).addingTimeInterval(86_400)
        send(.notNow, on: insight, at: date)
    }

    /// Moves an insight between the stack and the lifter's widgets.
    public func setPinned(_ insight: HomeInsight, _ pinned: Bool, at date: Date = .now) {
        insight.pinned = pinned
        send(pinned ? .pinned : .unpinned, on: insight, at: date)
    }

    /// Ends the finding and blocks its topic for 28 days, on every AI.
    public func dismiss(_ insight: HomeInsight, at date: Date = .now) {
        insight.status = .dismissed
        insight.pinned = false
        send(.dismissed, on: insight, at: date)
    }

    /// Ends the finding and blocks this kind of finding about this kind of topic for 90 days.
    public func showLess(_ insight: HomeInsight, at date: Date = .now) {
        insight.status = .dismissed
        insight.pinned = false
        send(.showLess, on: insight, at: date)
    }

    /// The lifter's answer to a Question, which the asking AI reads next time.
    public func answer(_ insight: HomeInsight, with answer: String, at date: Date = .now) {
        insight.answer = answer
        send(.answered, on: insight, answer: answer, at: date)
    }

    private func send(
        _ kind: InsightEventRecord.Kind, on insight: HomeInsight, answer: String? = nil, at date: Date
    ) {
        let event = HomeInsightEvent(insightID: insight.id, kind: kind, answer: answer, at: date)
        context.insert(event)
        Outbox.enqueue(.postInsightEvent, recordID: event.id, in: context, at: date)
        commit("home.insight")
    }
}
