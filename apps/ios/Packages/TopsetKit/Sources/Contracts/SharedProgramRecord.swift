import Foundation

/// What a friend's program link opens: GET /v1/programs/links/{code}
/// (packages/schema/src/friendProgram.ts). The whole program as anyone can
/// start it, with no weights or notes in it.
public struct SharedProgramRecord: Hashable, Sendable {
    /// Who sent the link.
    public var athleteID: String
    public var displayName: String
    /// The reader's own copy, once they started from this link or are the one who sent it.
    public var ownProgramID: String?
    /// Four people already run it together.
    public var full: Bool
    /// The program, starting whenever the reader says.
    public var plan: ProgramSpec
    /// Exercises the sender made that the program names.
    public var exercises: [CustomExerciseRecord]

    public init(
        athleteID: String, displayName: String, ownProgramID: String? = nil, full: Bool = false, plan: ProgramSpec,
        exercises: [CustomExerciseRecord] = []
    ) {
        self.athleteID = athleteID
        self.displayName = displayName
        self.ownProgramID = ownProgramID
        self.full = full
        self.plan = plan
        self.exercises = exercises
    }
}

extension SharedProgramRecord {
    /// "Connor", for a line that says who sent it.
    public var firstName: String { displayName.split(separator: " ").first.map(String.init) ?? displayName }
}

extension SharedProgramRecord: Decodable {
    enum CodingKeys: String, CodingKey {
        case full, name, goal, weeks, deload, ramp, schedule, progression, days, exercises
        case athleteID = "athlete_id"
        case displayName = "display_name"
        case ownProgramID = "own_program_id"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        athleteID = try container.decode(String.self, forKey: .athleteID)
        displayName = try container.decode(String.self, forKey: .displayName)
        ownProgramID = try container.decodeIfPresent(String.self, forKey: .ownProgramID)
        full = try container.decode(Bool.self, forKey: .full)
        plan = ProgramSpec(
            name: try container.decode(String.self, forKey: .name),
            goal: try container.decode(String.self, forKey: .goal),
            weeks: try container.decode(Int.self, forKey: .weeks),
            deload: try container.decodeIfPresent(PlanDeload.self, forKey: .deload),
            ramp: try container.decode(Bool.self, forKey: .ramp),
            schedule: try container.decode(PlanSchedule.self, forKey: .schedule),
            progression: try container.decode(PlanProgression.self, forKey: .progression),
            days: try container.decode([ProgramDay].self, forKey: .days))
        exercises = try container.decode([CustomExerciseRecord].self, forKey: .exercises)
    }
}

/// POST /v1/programs/links/{code}'s body: the reader's own copy, already on their phone.
public struct ProgramJoinRecord: Codable, Hashable, Sendable {
    public var programID: String

    public init(programID: String) { self.programID = programID }

    enum CodingKeys: String, CodingKey { case programID = "program_id" }
}
