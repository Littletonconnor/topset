import Foundation

/// One time a stopped program picked up again: the last day it ran, the day
/// it resumed and the program week it resumed at. Week `week` starts on
/// `resumedOn`; the days between belong to no program week. After a long break
/// that week is `easy`: two sets of each lift.
/// `ProgramResume` in packages/schema/src/program.ts.
public struct ProgramResume: Codable, Hashable, Sendable {
    /// "2026-11-18".
    public var stoppedOn: String
    /// "2026-12-10".
    public var resumedOn: String
    public var week: Int
    public var easy: Bool

    public init(stoppedOn: String, resumedOn: String, week: Int, easy: Bool = false) {
        self.stoppedOn = stoppedOn
        self.resumedOn = resumedOn
        self.week = week
        self.easy = easy
    }

    enum CodingKeys: String, CodingKey {
        case week, easy
        case stoppedOn = "stopped_on"
        case resumedOn = "resumed_on"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        stoppedOn = try container.decode(String.self, forKey: .stoppedOn)
        resumedOn = try container.decode(String.self, forKey: .resumedOn)
        week = try container.decode(Int.self, forKey: .week)
        easy = try container.decodeIfPresent(Bool.self, forKey: .easy) ?? false
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(stoppedOn, forKey: .stoppedOn)
        try container.encode(resumedOn, forKey: .resumedOn)
        try container.encode(week, forKey: .week)
        if easy { try container.encode(true, forKey: .easy) }
    }
}
