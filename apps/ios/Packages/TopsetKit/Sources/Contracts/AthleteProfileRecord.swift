import Foundation

/// What the phone sends to PUT /v1/me: `AthleteProfile` in
/// packages/schema/src/athlete.ts. Every key is written, null included, because
/// the contract never drops one. Vocabulary values travel as the schema's
/// strings ("intermediate", "mon").
public struct AthleteProfileRecord: Codable, Hashable, Sendable {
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
    public var goalNote: String?
    public var schedule: Schedule
    public var constraints: [Constraint]
    public var exerciseNotes: [ExerciseNote]
    public var bodyweightLb: Double?
    public var birthYear: Int?
    public var sex: String?

    public init(
        displayName: String, tz: String, experience: String, goal: String, goalNote: String?, schedule: Schedule,
        constraints: [Constraint], exerciseNotes: [ExerciseNote] = [], bodyweightLb: Double?, birthYear: Int?,
        sex: String?
    ) {
        self.displayName = displayName
        self.tz = tz
        self.experience = experience
        self.goal = goal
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
        case goalNote = "goal_note"
        case exerciseNotes = "exercise_notes"
        case bodyweightLb = "bodyweight_lb"
        case birthYear = "birth_year"
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(tz, forKey: .tz)
        try container.encode(experience, forKey: .experience)
        try container.encode(goal, forKey: .goal)
        try container.encode(goalNote, forKey: .goalNote)
        try container.encode(schedule, forKey: .schedule)
        try container.encode(constraints, forKey: .constraints)
        try container.encode(exerciseNotes, forKey: .exerciseNotes)
        try container.encode(bodyweightLb, forKey: .bodyweightLb)
        try container.encode(birthYear, forKey: .birthYear)
        try container.encode(sex, forKey: .sex)
    }
}
