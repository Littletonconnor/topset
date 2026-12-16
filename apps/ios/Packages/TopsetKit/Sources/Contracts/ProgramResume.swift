import Foundation

/// One time a stopped program picked up again: the last day it ran, the day
/// it resumed and the program week it resumed at. Week `week` starts on
/// `resumedOn`; the days between belong to no program week.
/// `ProgramResume` in packages/schema/src/program.ts.
public struct ProgramResume: Codable, Hashable, Sendable {
    /// "2026-11-18".
    public var stoppedOn: String
    /// "2026-12-10".
    public var resumedOn: String
    public var week: Int

    public init(stoppedOn: String, resumedOn: String, week: Int) {
        self.stoppedOn = stoppedOn
        self.resumedOn = resumedOn
        self.week = week
    }

    enum CodingKeys: String, CodingKey {
        case week
        case stoppedOn = "stopped_on"
        case resumedOn = "resumed_on"
    }
}
