import Foundation

/// What a run adds to its distance and time: `RunDetail` in packages/schema/src/log.ts.
/// Heart rate and splits are nil or empty when nothing measured them.
public struct RunDetailRecord: Codable, Hashable, Sendable {
    /// One split: a whole mile or km, the last one shorter.
    public struct Split: Codable, Hashable, Sendable {
        public var meters: Double
        public var seconds: Int
        public var avgBpm: Int?

        public init(meters: Double, seconds: Int, avgBpm: Int?) {
            self.meters = meters
            self.seconds = seconds
            self.avgBpm = avgBpm
        }

        enum CodingKeys: String, CodingKey {
            case meters, seconds
            case avgBpm = "avg_bpm"
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            meters = try container.decode(Double.self, forKey: .meters)
            seconds = try container.decode(Int.self, forKey: .seconds)
            avgBpm = try container.decodeIfPresent(Int.self, forKey: .avgBpm)
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(meters, forKey: .meters)
            try container.encode(seconds, forKey: .seconds)
            try container.encode(avgBpm, forKey: .avgBpm)
        }
    }

    public var avgBpm: Int?
    public var maxBpm: Int?
    public var elevationGainM: Double?
    /// Counted on a walk or a treadmill run.
    public var steps: Int?
    public var splits: [Split]

    public init(avgBpm: Int?, maxBpm: Int?, elevationGainM: Double?, steps: Int? = nil, splits: [Split]) {
        self.avgBpm = avgBpm
        self.maxBpm = maxBpm
        self.elevationGainM = elevationGainM
        self.steps = steps
        self.splits = splits
    }

    enum CodingKeys: String, CodingKey {
        case steps, splits
        case avgBpm = "avg_bpm"
        case maxBpm = "max_bpm"
        case elevationGainM = "elevation_gain_m"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        avgBpm = try container.decodeIfPresent(Int.self, forKey: .avgBpm)
        maxBpm = try container.decodeIfPresent(Int.self, forKey: .maxBpm)
        elevationGainM = try container.decodeIfPresent(Double.self, forKey: .elevationGainM)
        steps = try container.decodeIfPresent(Int.self, forKey: .steps)
        splits = try container.decodeIfPresent([Split].self, forKey: .splits) ?? []
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(avgBpm, forKey: .avgBpm)
        try container.encode(maxBpm, forKey: .maxBpm)
        try container.encode(elevationGainM, forKey: .elevationGainM)
        try container.encode(steps, forKey: .steps)
        try container.encode(splits, forKey: .splits)
    }
}
