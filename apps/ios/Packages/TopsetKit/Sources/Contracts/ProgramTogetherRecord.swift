import Foundation

// The same program run with friends: packages/schema/src/friendProgram.ts.

/// The reader's running program and the friends on it with them, part of GET /v1/friends.
public struct ProgramTogetherRecord: Codable, Hashable, Sendable {
    public var programID: String
    public var partners: [ProgramPartnerRecord]

    public init(programID: String, partners: [ProgramPartnerRecord]) {
        self.programID = programID
        self.partners = partners
    }

    /// Without one friend; nil once nobody is left on it.
    public func without(_ friendID: String) -> Self? {
        let left = partners.filter { $0.athleteID != friendID }
        return left.isEmpty ? nil : Self(programID: programID, partners: left)
    }

    enum CodingKeys: String, CodingKey {
        case partners
        case programID = "program_id"
    }
}

/// A friend on the same program, in their own week of it.
public struct ProgramPartnerRecord: Codable, Hashable, Sendable, Identifiable {
    /// One of the days they run it on.
    public struct Day: Codable, Hashable, Sendable {
        public var dayKey: String
        public var name: String
        public var weekday: Weekday?

        public init(dayKey: String, name: String, weekday: Weekday?) {
            self.dayKey = dayKey
            self.name = name
            self.weekday = weekday
        }

        enum CodingKeys: String, CodingKey {
            case name, weekday
            case dayKey = "day_key"
        }
    }

    public var athleteID: String
    public var displayName: String
    /// The week they are in; nil before their first day and after their last.
    public var week: Int?
    public var weeks: Int
    /// "2026-12-28", while their first day is still ahead.
    public var startsOn: String?
    public var days: [Day]
    /// When false, `done` is empty and says nothing.
    public var sharesDays: Bool
    /// The program's workouts done this week, in the order done.
    public var done: [PartnerWorkoutRecord]

    public var id: String { athleteID }
    /// "Maya", for a line that says what they did.
    public var firstName: String { displayName.split(separator: " ").first.map(String.init) ?? displayName }

    public init(
        athleteID: String, displayName: String, week: Int?, weeks: Int, startsOn: String? = nil, days: [Day],
        sharesDays: Bool = true, done: [PartnerWorkoutRecord] = []
    ) {
        self.athleteID = athleteID
        self.displayName = displayName
        self.week = week
        self.weeks = weeks
        self.startsOn = startsOn
        self.days = days
        self.sharesDays = sharesDays
        self.done = done
    }

    enum CodingKeys: String, CodingKey {
        case week, weeks, days, done
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case startsOn = "starts_on"
        case sharesDays = "shares_days"
    }
}

/// One of the program's workouts, done this week.
public struct PartnerWorkoutRecord: Codable, Hashable, Sendable {
    public var sessionID: String
    public var dayKey: String
    /// "2026-12-26".
    public var localDate: String
    /// In the order done: empty while they keep their strength private, with no sets while their weights are yet to show.
    public var lifts: [FriendLiftRecord]

    public init(sessionID: String, dayKey: String, localDate: String, lifts: [FriendLiftRecord]) {
        self.sessionID = sessionID
        self.dayKey = dayKey
        self.localDate = localDate
        self.lifts = lifts
    }

    enum CodingKeys: String, CodingKey {
        case lifts
        case sessionID = "session_id"
        case dayKey = "day_key"
        case localDate = "local_date"
    }
}
