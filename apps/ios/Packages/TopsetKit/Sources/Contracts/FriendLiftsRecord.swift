import Foundation

// Friends on one lift, for a friend's page of it: packages/schema/src/friendLifts.ts.

extension FriendRecord {
    /// A copy saved before friends' lifts, their days or who joined from a link has none.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            athleteID: try values.decode(String.self, forKey: .athleteID),
            displayName: try values.decode(String.self, forKey: .displayName),
            me: try values.decode(Bool.self, forKey: .me),
            friendsSince: try values.decodeIfPresent(Date.self, forKey: .friendsSince),
            joinedYou: try values.decodeIfPresent(Bool.self, forKey: .joinedYou) ?? false,
            saidYes: try values.decodeIfPresent(Bool.self, forKey: .saidYes) ?? false,
            week: try values.decodeIfPresent(FriendWeekRecord.self, forKey: .week),
            lifts: try values.decodeIfPresent([String].self, forKey: .lifts) ?? [],
            days: try values.decodeIfPresent([String].self, forKey: .days) ?? [],
            bestDays: try values.decodeIfPresent([String].self, forKey: .bestDays),
            usualWeekM: try values.decodeIfPresent(Double.self, forKey: .usualWeekM))
    }
}

/// One day a friend trained the lift.
public struct FriendLiftDayRecord: Codable, Hashable, Sendable {
    /// "2026-12-18".
    public var localDate: String
    /// Percent their est. max stood above the first day here.
    public var gainPct: Double?
    /// Only when the friend shares weights.
    public var e1rmLb: Double?
    public var topSet: FriendLiftRecord.TopSet?
    /// Every working set, in order; nil in a copy saved before the server sent them.
    public var sets: [FriendLiftRecord.TopSet]?

    enum CodingKeys: String, CodingKey {
        case sets
        case localDate = "local_date"
        case gainPct = "gain_pct"
        case e1rmLb = "e1rm_lb"
        case topSet = "top_set"
    }
}

/// A friend's last 6 months on one lift.
public struct FriendLiftHistoryRecord: Codable, Hashable, Sendable, Identifiable {
    public var athleteID: String
    public var displayName: String
    /// Whether the days carry their weights.
    public var weights: Bool
    /// "beginner" to "elite".
    public var level: String?
    /// Percent the est. max rose in 12 weeks.
    public var gainPct: Double?
    /// Times they trained it in the last 4 weeks.
    public var times: Int
    /// Oldest first.
    public var days: [FriendLiftDayRecord]

    public var id: String { athleteID }

    enum CodingKeys: String, CodingKey {
        case weights, level, times, days
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case gainPct = "gain_pct"
    }
}

/// GET /v1/friends/lifts/{exerciseId}.
public struct FriendLiftsRecord: Codable, Hashable, Sendable {
    public var exerciseID: String
    /// Whoever trained it last first.
    public var friends: [FriendLiftHistoryRecord]

    enum CodingKeys: String, CodingKey {
        case friends
        case exerciseID = "exercise_id"
    }
}

extension FriendLiftsRecord {
    /// This answer about one friend put into the phone's copy, where they stand first; gone from it when the answer
    /// has nothing of theirs. A server that answers with everyone replaces everyone.
    public func replacing(_ friendID: String, in stored: FriendLiftsRecord?) -> FriendLiftsRecord {
        let answered = Set(friends.map(\.athleteID)).union([friendID])
        var merged = self
        merged.friends += (stored?.friends ?? []).filter { !answered.contains($0.athleteID) }
        return merged
    }
}
