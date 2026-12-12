import Contracts
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Home: the lifter's layout and goals go up whole; insights from every AI
/// come down, and what the lifter did to each goes up as an event.
extension TopsetAPI {
    /// The layout another phone sent, or nil before any phone has.
    public func homeLayout() async throws -> HomeLayoutRecord? {
        let data = try await send(.getHomeLayout, alsoAccepting: [404])
        return try? WireFormat.decoder().decode(HomeLayoutRecord.self, from: data)
    }

    /// Replaces the layout whole. Idempotent.
    public func putHomeLayout(_ layout: HomeLayoutRecord) async throws {
        try await send(.putHomeLayout, body: layout)
    }

    public func goals() async throws -> [LifterGoalRecord] {
        try await fetch(.listGoals, as: LifterGoalList.self).goals
    }

    /// Creates or replaces a goal. Idempotent.
    public func putGoal(_ goal: LifterGoalRecord) async throws {
        try await send(.putGoal(id: goal.id.rawValue), body: goal)
    }

    /// Active and pinned insights, and the blocks the lifter's dismissals made.
    public func insights() async throws -> InsightList {
        try await fetch(.listInsights, as: InsightList.self)
    }

    /// Records one tap on an insight. An insight the server no longer has counts as done.
    public func postInsightEvent(_ insightID: InsightID, _ event: InsightEventRecord) async throws {
        try await send(.postInsightEvent(id: insightID.rawValue), body: event, alsoAccepting: [404])
    }

    /// Lifts a dismissal early. Idempotent.
    public func deleteSuppression(_ id: SuppressionID) async throws {
        try await send(.deleteSuppression(id: id.rawValue), alsoAccepting: [404])
    }
}
