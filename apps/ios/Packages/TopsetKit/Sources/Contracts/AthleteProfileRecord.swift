import Foundation

/// What the phone sends to PUT /v1/me: `AthleteProfile` in
/// packages/schema/src/athlete.ts. Every key is written, null included, because
/// the contract never drops one. Vocabulary values travel as the schema's
/// strings ("intermediate", "mon").
public struct AthleteProfileRecord: Codable, Hashable, Sendable {
    /// The name sent for a lifter who hasn't given one; the server knows it as no name.
    public static let placeholderName = "Lifter"

    public struct Schedule: Codable, Hashable, Sendable {
        public var days: [String]
        public var sessionMinutes: Int

        public init(days: [String], sessionMinutes: Int) {
            self.days = days
            self.sessionMinutes = sessionMinutes
        }

        enum CodingKeys: String, CodingKey {
            case days
            case sessionMinutes = "session_minutes"
        }
    }

    /// "left shoulder", "no overhead pressing". AIs read these before suggesting an exercise.
    public struct Constraint: Codable, Hashable, Sendable {
        public var area: String
        public var note: String
        public var since: String?

        public init(area: String, note: String, since: String?) {
            self.area = area
            self.note = note
            self.since = since
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(area, forKey: .area)
            try container.encode(note, forKey: .note)
            try container.encode(since, forKey: .since)
        }
    }

    /// A note pinned to one exercise ("Seat 4, pin 6"), shown every time it comes up.
    public struct ExerciseNote: Codable, Hashable, Sendable {
        public var exerciseID: String
        public var note: String

        public init(exerciseID: String, note: String) {
            self.exerciseID = exerciseID
            self.note = note
        }

        enum CodingKeys: String, CodingKey {
            case note
            case exerciseID = "exercise_id"
        }
    }

    public var displayName: String
    public var tz: String
    public var experience: String
    public var goal: String
    /// False while experience and goal are defaults the lifter hasn't answered. A server from before it sends none.
    public var basicsAnswered: Bool
    public var goalNote: String?
    public var schedule: Schedule
    public var constraints: [Constraint]
    public var exerciseNotes: [ExerciseNote]
    public var bodyweightLb: Double?
    public var birthYear: Int?
    public var sex: String?

    public init(
        displayName: String, tz: String, experience: String, goal: String, basicsAnswered: Bool = true,
        goalNote: String?, schedule: Schedule, constraints: [Constraint], exerciseNotes: [ExerciseNote] = [],
        bodyweightLb: Double?, birthYear: Int?,
        sex: String?
    ) {
        self.displayName = displayName
        self.tz = tz
        self.experience = experience
        self.goal = goal
        self.basicsAnswered = basicsAnswered
        self.goalNote = goalNote
        self.schedule = schedule
        self.constraints = constraints
        self.exerciseNotes = exerciseNotes
        self.bodyweightLb = bodyweightLb
        self.birthYear = birthYear
        self.sex = sex
    }

    enum CodingKeys: String, CodingKey {
        case tz, experience, goal, schedule, constraints, sex
        case displayName = "display_name"
        case basicsAnswered = "basics_answered"
        case goalNote = "goal_note"
        case exerciseNotes = "exercise_notes"
        case bodyweightLb = "bodyweight_lb"
        case birthYear = "birth_year"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        displayName = try container.decode(String.self, forKey: .displayName)
        tz = try container.decode(String.self, forKey: .tz)
        experience = try container.decode(String.self, forKey: .experience)
        goal = try container.decode(String.self, forKey: .goal)
        basicsAnswered = try container.decodeIfPresent(Bool.self, forKey: .basicsAnswered) ?? true
        goalNote = try container.decodeIfPresent(String.self, forKey: .goalNote)
        schedule = try container.decode(Schedule.self, forKey: .schedule)
        constraints = try container.decode([Constraint].self, forKey: .constraints)
        exerciseNotes = try container.decode([ExerciseNote].self, forKey: .exerciseNotes)
        bodyweightLb = try container.decodeIfPresent(Double.self, forKey: .bodyweightLb)
        birthYear = try container.decodeIfPresent(Int.self, forKey: .birthYear)
        sex = try container.decodeIfPresent(String.self, forKey: .sex)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(tz, forKey: .tz)
        try container.encode(experience, forKey: .experience)
        try container.encode(goal, forKey: .goal)
        try container.encode(basicsAnswered, forKey: .basicsAnswered)
        try container.encode(goalNote, forKey: .goalNote)
        try container.encode(schedule, forKey: .schedule)
        try container.encode(constraints, forKey: .constraints)
        try container.encode(exerciseNotes, forKey: .exerciseNotes)
        try container.encode(bodyweightLb, forKey: .bodyweightLb)
        try container.encode(birthYear, forKey: .birthYear)
        try container.encode(sex, forKey: .sex)
    }
}
