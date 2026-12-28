import Foundation

/// Wins, losses and ties in weeks, duels, miles duels and cardio minutes between two lifters.
public struct HeadToHeadRecord: Codable, Hashable, Sendable {
    public var won: Int
    public var lost: Int
    public var tied: Int

    public init(won: Int, lost: Int, tied: Int) {
        self.won = won
        self.lost = lost
        self.tied = tied
    }
}

/// GET /v1/friends/challenges.
public struct ChallengesRecord: Codable, Hashable, Sendable {
    public var invites: [ChallengeRecord]
    public var running: [ChallengeRecord]
    /// Finished, newest first, the last 12 months.
    public var past: [ChallengeResultRecord]
    public var trophies: [TrophyCountRecord]

    enum CodingKeys: String, CodingKey { case invites, running, past, trophies }

    public static let empty = ChallengesRecord(invites: [], running: [], past: [], trophies: [])

    public init(
        invites: [ChallengeRecord], running: [ChallengeRecord], past: [ChallengeResultRecord],
        trophies: [TrophyCountRecord]
    ) {
        self.invites = invites
        self.running = running
        self.past = past
        self.trophies = trophies
    }
}

extension ChallengesRecord {
    /// Leaves out challenges and trophies newer than this build.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            invites: try values.known(ChallengeRecord.self, forKey: .invites),
            running: try values.known(ChallengeRecord.self, forKey: .running),
            past: try values.known(ChallengeResultRecord.self, forKey: .past),
            trophies: try values.known(TrophyCountRecord.self, forKey: .trophies))
    }
}
