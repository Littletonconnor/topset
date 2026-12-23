import Foundation

/// The week the lifter and their friends share, in GET /v1/friends: a plate
/// on their own bar for each planned workout done, and how far each has walked and
/// run since Monday. Someone who hides their days is on neither.
public struct WeekTogetherRecord: Codable, Hashable, Sendable {
    /// One planned workout done.
    public struct Plate: Codable, Hashable, Sendable {
        public var athleteID: String
        /// "2026-12-21".
        public var localDate: String
        /// A new best that day, for someone who shares their workouts.
        public var newBest: Bool

        public init(athleteID: String, localDate: String, newBest: Bool = false) {
            self.athleteID = athleteID
            self.localDate = localDate
            self.newBest = newBest
        }

        enum CodingKeys: String, CodingKey {
            case athleteID = "athlete_id"
            case localDate = "local_date"
            case newBest = "new_best"
        }
    }

    public struct Distance: Codable, Hashable, Sendable {
        public var athleteID: String
        public var metres: Double

        public init(athleteID: String, metres: Double) {
            self.athleteID = athleteID
            self.metres = metres
        }

        enum CodingKeys: String, CodingKey {
            case metres
            case athleteID = "athlete_id"
        }
    }

    /// The Monday it starts, "2026-12-21".
    public var from: String?
    /// Workouts everyone's plans hold this week: how many plates fill every bar.
    public var planned: Int
    /// Oldest first.
    public var plates: [Plate]
    /// Furthest first, only people who have walked or run.
    public var distances: [Distance]

    public init(from: String?, planned: Int, plates: [Plate], distances: [Distance]) {
        self.from = from
        self.planned = planned
        self.plates = plates
        self.distances = distances
    }

    /// This week as it starts on `monday`: a copy kept from last week is an
    /// empty bar with the same plan, and everyone back at the start.
    public func current(monday: String) -> WeekTogetherRecord {
        from == monday ? self : WeekTogetherRecord(from: monday, planned: planned, plates: [], distances: [])
    }

    /// The week with the lifter's own training from the phone added, so a
    /// workout is on the bar before the server has heard of it.
    ///
    /// - Parameters:
    ///   - id: the lifter's athlete id.
    ///   - days: the days they lifted this week, oldest first.
    ///   - metres: how far they walked and ran this week.
    ///   - plan: how many workouts their own plan holds; nil with no plan, when each workout is its own plate.
    public func adding(_ id: String, days: [String], metres: Double, plan: Int?) -> WeekTogetherRecord {
        var week = self
        let sent = plates.filter { $0.athleteID == id }
        let known = Set(sent.map(\.localDate))
        let room = max(0, (plan ?? .max) - sent.count)
        let new = days.filter { !known.contains($0) }.prefix(room)
        week.plates += new.map { Plate(athleteID: id, localDate: $0) }
        if plan == nil { week.planned += new.count }
        let heard = distances.first { $0.athleteID == id }?.metres ?? 0
        if metres > heard {
            week.distances.removeAll { $0.athleteID == id }
            week.distances.append(Distance(athleteID: id, metres: metres))
            week.distances.sort { $0.metres > $1.metres }
        }
        return week
    }

    /// The week once a friend is gone, with the plates and the plan they brought.
    public func without(_ id: String, planned theirs: Int?) -> WeekTogetherRecord {
        var week = self
        let count = plates.count { $0.athleteID == id }
        week.plates.removeAll { $0.athleteID == id }
        week.distances.removeAll { $0.athleteID == id }
        week.planned = max(week.plates.count, planned - (theirs ?? count))
        return week
    }
}
