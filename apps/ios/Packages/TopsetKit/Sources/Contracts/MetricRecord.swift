import Foundation

// Body metrics as the phone sends them: `MetricUpload` and `MetricBatch` in
// packages/schema/src/body.ts. Hand-written like SessionRecord; keep the field
// names identical.

/// The metrics Topset reads from Apple Health or the lifter types in. The
/// unit is in the name: lengths are inches, body fat a percentage.
public enum MetricKind: String, Codable, CaseIterable, Sendable {
    case hrvMs = "hrv_ms"
    case restingHrBpm = "resting_hr_bpm"
    case sleepMin = "sleep_min"
    case bodyweightLb = "bodyweight_lb"
    case bodyFatPct = "body_fat_pct"
    case waistIn = "waist_in"
    case chestIn = "chest_in"
    case hipsIn = "hips_in"
    case neckIn = "neck_in"
    case shouldersIn = "shoulders_in"
    case upperArmIn = "upper_arm_in"
    case forearmIn = "forearm_in"
    case thighIn = "thigh_in"
    case calfIn = "calf_in"

    /// What the lifter logs about their body, in the order the Body screen lists it.
    public static let body: [MetricKind] = [
        .bodyweightLb, .bodyFatPct, .waistIn, .chestIn, .hipsIn, .neckIn, .shouldersIn, .upperArmIn, .forearmIn,
        .thighIn, .calfIn,
    ]

    /// The measurements stored in inches.
    public static let lengths: [MetricKind] = [
        .waistIn, .chestIn, .hipsIn, .neckIn, .shouldersIn, .upperArmIn, .forearmIn, .thighIn, .calfIn,
    ]
}

/// A measure is its own id, so a screen can open a sheet for one.
extension MetricKind: Identifiable {
    public var id: String { rawValue }
}

/// One metric for one day: the day's average, total or latest value.
public struct MetricRecord: Codable, Hashable, Sendable {
    public var type: MetricKind
    public var value: Double
    public var measuredAt: Date
    /// "2026-12-11". Sleep counts toward the day the lifter wakes up.
    public var localDate: String
    /// "hrv_ms:2026-12-11": the same day sent again replaces its value.
    public var externalID: String
    /// True removes the day's value: an entry the lifter deleted. Sent only when true.
    public var deleted: Bool

    public init(type: MetricKind, value: Double, measuredAt: Date, localDate: String, deleted: Bool = false) {
        self.type = type
        self.value = value
        self.measuredAt = measuredAt
        self.localDate = localDate
        externalID = Self.externalID(type, localDate)
        self.deleted = deleted
    }

    /// One id per metric per day.
    public static func externalID(_ type: MetricKind, _ localDate: String) -> String {
        "\(type.rawValue):\(localDate)"
    }

    enum CodingKeys: String, CodingKey {
        case type, value
        case measuredAt = "measured_at"
        case localDate = "local_date"
        case externalID = "external_id"
        case deleted
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(MetricKind.self, forKey: .type)
        value = try container.decode(Double.self, forKey: .value)
        measuredAt = try container.decode(Date.self, forKey: .measuredAt)
        localDate = try container.decode(String.self, forKey: .localDate)
        externalID = try container.decode(String.self, forKey: .externalID)
        deleted = try container.decodeIfPresent(Bool.self, forKey: .deleted) ?? false
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(value, forKey: .value)
        try container.encode(measuredAt, forKey: .measuredAt)
        try container.encode(localDate, forKey: .localDate)
        try container.encode(externalID, forKey: .externalID)
        if deleted { try container.encode(true, forKey: .deleted) }
    }
}

/// POST /v1/metrics: up to `limit` metrics from one source: "apple_health"
/// for what the phone read from Health, "manual" for what the lifter typed.
public struct MetricBatchRecord: Codable, Hashable, Sendable {
    /// The most metrics one request may carry.
    public static let limit = 500
    public static let appleHealth = "apple_health"
    public static let manual = "manual"

    public var provider: String
    public var metrics: [MetricRecord]

    public init(provider: String = Self.appleHealth, metrics: [MetricRecord]) {
        self.provider = provider
        self.metrics = metrics
    }
}
