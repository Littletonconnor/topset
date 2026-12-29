import Foundation

/// GET /v1/latest: everything an open app keeps fresh, in one answer. Each part
/// is what its own route sends, or nil while the copy whose stamp the phone sent
/// still stands.
public struct LatestRecord: Decodable, Sendable {
    /// One part and the stamp to send back next time: the API's `tag`.
    public struct Part<Value: Decodable & Sendable>: Decodable, Sendable {
        public var stamp: String
        public var value: Value?

        enum CodingKeys: String, CodingKey {
            case stamp = "tag"
            case value
        }
    }

    public var proposals: Part<ProposalList>
    public var connections: Part<AIConnectionList>
    public var reports: Part<SavedReportList>
    public var goals: Part<LifterGoalList>
    public var insights: Part<InsightList>
    public var friends: Part<FriendsTabRecord>
    public var challenges: Part<ChallengesRecord>
    /// Nil from a server from before features.
    public var features: Part<FeatureListRecord>?

    /// Every part's stamp, by its name in the answer.
    public var stamps: [String: String] {
        var stamps = [
            "proposals": proposals.stamp, "connections": connections.stamp, "reports": reports.stamp,
            "goals": goals.stamp,
            "insights": insights.stamp, "friends": friends.stamp, "challenges": challenges.stamp,
        ]
        stamps["features"] = features?.stamp
        return stamps
    }

    /// How many parts came whole.
    public var changed: Int {
        let came = [
            proposals.value != nil, connections.value != nil, reports.value != nil, goals.value != nil,
            insights.value != nil, friends.value != nil, challenges.value != nil, features?.value != nil,
        ]
        return came.count { $0 }
    }
}
