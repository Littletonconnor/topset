import Foundation

// GET /v1/friends/leaderboard's body: packages/schema/src/friendLeaderboard.ts.
// Ids stay strings. Codable both ways, so the phone keeps the last answer and
// the leaderboard opens with it.

/// The lifter and their friends: challenges won, records, weeks finished and new bests.
public struct FriendLeaderboardRecord: Codable, Hashable, Sendable {
    /// One lifter; nil where that friend doesn't share it.
    public struct Leader: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        public var displayName: String
        public var me: Bool
        /// One for each challenge won, the kind won most first.
        public var trophies: [TrophyCountRecord]
        /// Whether they finished their plan in each week, oldest first, this week last.
        public var weeks: [Bool]?
        public var newBests: Int?
        public var id: String { athleteID }

        enum CodingKeys: String, CodingKey {
            case me, trophies, weeks
            case athleteID = "athlete_id"
            case displayName = "display_name"
            case newBests = "new_bests"
        }
    }

    public enum RecordKind: String, Codable, Hashable, Sendable, CaseIterable {
        case lift
        case pullUps = "pull_ups"
        case mostAdded = "most_added"
        case fastestMile = "fastest_mile"
        case longestOuting = "longest_outing"
    }

    /// One lifter's best at a record.
    public struct Entry: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        /// Pounds for a lift or the most added to one, reps, seconds for a mile, or metres.
        public var value: Double
        /// The set an est. max comes from.
        public var set: FriendLiftRecord.TopSet?
        /// The lift added to most.
        public var exerciseID: String?
        /// The day of a mile, a run or a walk.
        public var localDate: String?
        public var id: String { athleteID }

        enum CodingKeys: String, CodingKey {
            case value, set
            case athleteID = "athlete_id"
            case exerciseID = "exercise_id"
            case localDate = "local_date"
        }
    }

    public struct Record: Codable, Hashable, Sendable, Identifiable {
        public var kind: RecordKind
        /// The lift whose est. max it ranks.
        public var exerciseID: String?
        /// The best first, and at least one.
        public var entries: [Entry]
        /// Friends who keep the figure private.
        public var `private`: [String]
        public var id: String { [kind.rawValue, exerciseID].compactMap { $0 }.joined(separator: ":") }

        enum CodingKeys: String, CodingKey {
            case kind, entries, `private`
            case exerciseID = "exercise_id"
        }
    }

    /// A new best, from someone who shares their days and weights.
    public struct Best: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        public var exerciseID: String
        public var localDate: String
        public var e1rmLb: Double
        public var wasLb: Double
        public var id: String { "\(athleteID):\(exerciseID):\(localDate)" }

        enum CodingKeys: String, CodingKey {
            case athleteID = "athlete_id"
            case exerciseID = "exercise_id"
            case localDate = "local_date"
            case e1rmLb = "e1rm_lb"
            case wasLb = "was_lb"
        }
    }

    /// The Monday of the first week.
    public var from: String
    /// The lifter first, then friends by name. Empty without friends.
    public var people: [Leader]
    public var records: [Record]
    /// The latest new bests, newest first.
    public var bests: [Best]

    /// Without someone who is no longer a friend, and any record only they held.
    public func without(_ athleteID: String) -> Self {
        var kept = self
        kept.people.removeAll { $0.athleteID == athleteID }
        kept.bests.removeAll { $0.athleteID == athleteID }
        kept.records = records.compactMap { record in
            var record = record
            record.entries.removeAll { $0.athleteID == athleteID }
            record.private.removeAll { $0 == athleteID }
            return record.entries.isEmpty ? nil : record
        }
        return kept
    }

    /// The records the lifter now holds alone that a friend was ahead on, or level at, before.
    public func taken(since old: Self) -> [String] {
        guard let me = people.first(where: \.me)?.athleteID else { return [] }
        return records.filter { record in
            guard record.entries.first?.athleteID == me, record.entries.count > 1,
                record.entries[1].value != record.entries[0].value
            else { return false }
            guard let was = old.records.first(where: { $0.id == record.id }), let best = was.entries.first,
                let mine = record.entries.first?.value
            else { return false }
            let now = record.entries.first { $0.athleteID == best.athleteID }
            // The friend who held it is still on the board, and the lifter beat what they held it with.
            return best.athleteID != me && now != nil
                && (record.kind == .fastestMile ? mine < best.value : mine > best.value)
        }.map(\.id)
    }
}

/// Trophies and records newer than this build are left out.
extension FriendLeaderboardRecord.Leader {
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            athleteID: try values.decode(String.self, forKey: .athleteID),
            displayName: try values.decode(String.self, forKey: .displayName),
            me: try values.decode(Bool.self, forKey: .me),
            trophies: try values.known(TrophyCountRecord.self, forKey: .trophies),
            weeks: try values.decodeIfPresent([Bool].self, forKey: .weeks),
            newBests: try values.decodeIfPresent(Int.self, forKey: .newBests))
    }
}

extension FriendLeaderboardRecord {
    enum CodingKeys: String, CodingKey { case from, people, records, bests }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            from: try values.decode(String.self, forKey: .from),
            people: try values.decode([Leader].self, forKey: .people),
            records: try values.known(Record.self, forKey: .records),
            bests: try values.decode([Best].self, forKey: .bests))
    }
}
