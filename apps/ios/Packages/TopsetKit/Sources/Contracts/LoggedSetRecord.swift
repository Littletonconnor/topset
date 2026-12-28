import Foundation

/// One set: `LoggedSet` in packages/schema/src/log.ts. The core record.
public struct LoggedSetRecord: Codable, Hashable, Sendable {
    public enum SetType: String, Codable, Sendable {
        case warmup, working, drop, failure, mini
    }

    public enum LoggedVia: String, Codable, Sendable {
        case row, dock
        case liveActivity = "live_activity"
        case watch, agent, `import`
    }

    /// The pre-filled target, so "as prescribed" and "nudged" can be told apart.
    public struct Planned: Codable, Hashable, Sendable {
        public var loadLb: Double?
        public var reps: Int?

        public init(loadLb: Double?, reps: Int?) {
            self.loadLb = loadLb
            self.reps = reps
        }

        enum CodingKeys: String, CodingKey {
            case loadLb = "load_lb"
            case reps
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            loadLb = try container.decodeIfPresent(Double.self, forKey: .loadLb)
            reps = try container.decodeIfPresent(Int.self, forKey: .reps)
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(loadLb, forKey: .loadLb)
            try container.encode(reps, forKey: .reps)
        }
    }

    public var id: SetID
    public var meta: RowMeta
    /// Order within the exercise, warm-ups first. Starts at 1.
    public var position: Int
    public var type: SetType
    public var loadLb: Double?
    /// The load looks mistyped, and the lifter hasn't fixed or confirmed it.
    public var loadInDoubt: Bool
    public var reps: Int?
    /// Seconds, for holds and cardio.
    public var durationS: Double?
    /// Metres, for carries and cardio.
    public var distanceM: Double?
    /// nil when not logged.
    public var rpe: Double?
    public var completedAt: Date
    public var loggedVia: LoggedVia
    public var planned: Planned?
    public var editCount: Int

    public init(
        id: SetID,
        meta: RowMeta,
        position: Int,
        type: SetType,
        loadLb: Double?,
        loadInDoubt: Bool = false,
        reps: Int?,
        durationS: Double? = nil,
        distanceM: Double? = nil,
        rpe: Double?,
        completedAt: Date,
        loggedVia: LoggedVia,
        planned: Planned?,
        editCount: Int
    ) {
        self.id = id
        self.meta = meta
        self.position = position
        self.type = type
        self.loadLb = loadLb
        self.loadInDoubt = loadInDoubt
        self.reps = reps
        self.durationS = durationS
        self.distanceM = distanceM
        self.rpe = rpe
        self.completedAt = completedAt
        self.loggedVia = loggedVia
        self.planned = planned
        self.editCount = editCount
    }
}
