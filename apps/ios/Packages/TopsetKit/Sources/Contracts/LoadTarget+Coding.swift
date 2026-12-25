// Coding for a prescription's target, as packages/schema/src/target.ts
// writes it. Every nullable field is written as null, never left out.

extension LoadTarget: Codable {
    enum CodingKeys: String, CodingKey {
        case kind
        case loadLb = "load_lb"
        case pct
        case maxLb = "max_lb"
        case addedLb = "added_lb"
        case seconds
        case maxSeconds = "max_seconds"
        case meters
        case maxMeters = "max_meters"
        case assistLb = "assist_lb"
    }

    private enum Kind: String, Codable {
        case load
        case pctE1RM = "pct_e1rm"
        case rpe
        case bodyweight
        case time
        case distance
        case assisted
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .kind) {
        case .load: self = .load(lb: try container.decode(Double.self, forKey: .loadLb))
        case .pctE1RM:
            self = .percentOfE1RM(
                try container.decode(Double.self, forKey: .pct),
                maxLb: try container.decodeIfPresent(Double.self, forKey: .maxLb))
        case .rpe: self = .rpe
        case .bodyweight: self = .bodyweight(addedLb: try container.decodeIfPresent(Double.self, forKey: .addedLb))
        case .time:
            self = .time(
                seconds: try container.decode(Int.self, forKey: .seconds),
                maxSeconds: try container.decodeIfPresent(Int.self, forKey: .maxSeconds),
                loadLb: try container.decodeIfPresent(Double.self, forKey: .loadLb))
        case .distance:
            self = .distance(
                meters: try container.decode(Double.self, forKey: .meters),
                maxMeters: try container.decodeIfPresent(Double.self, forKey: .maxMeters),
                loadLb: try container.decodeIfPresent(Double.self, forKey: .loadLb),
                seconds: try container.decodeIfPresent(Int.self, forKey: .seconds))
        case .assisted: self = .assisted(assistLb: try container.decode(Double.self, forKey: .assistLb))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .load(let lb):
            try container.encode(Kind.load, forKey: .kind)
            try container.encode(lb, forKey: .loadLb)
        case .percentOfE1RM(let pct, let max):
            try container.encode(Kind.pctE1RM, forKey: .kind)
            try container.encode(pct, forKey: .pct)
            try container.encode(max, forKey: .maxLb)
        case .rpe:
            try container.encode(Kind.rpe, forKey: .kind)
        case .bodyweight(let added):
            try container.encode(Kind.bodyweight, forKey: .kind)
            try container.encode(added, forKey: .addedLb)
        case .time(let seconds, let maxSeconds, let loadLb):
            try container.encode(Kind.time, forKey: .kind)
            try container.encode(seconds, forKey: .seconds)
            try container.encode(maxSeconds, forKey: .maxSeconds)
            try container.encode(loadLb, forKey: .loadLb)
        case .distance(let meters, let maxMeters, let loadLb, let seconds):
            try container.encode(Kind.distance, forKey: .kind)
            try container.encode(meters, forKey: .meters)
            try container.encode(maxMeters, forKey: .maxMeters)
            try container.encode(loadLb, forKey: .loadLb)
            try container.encode(seconds, forKey: .seconds)
        case .assisted(let help):
            try container.encode(Kind.assisted, forKey: .kind)
            try container.encode(help, forKey: .assistLb)
        }
    }
}
