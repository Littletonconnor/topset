import Foundation

// Body metrics as the phone sends them: `MetricUpload` and `MetricBatch` in
// packages/schema/src/body.ts. Hand-written like SessionRecord; keep the field
// names identical.

/// The metrics Topset reads from Apple Health. The unit is in the name.
public enum MetricKind: String, Codable, CaseIterable, Sendable {
    case hrvMs = "hrv_ms"
    case restingHrBpm = "resting_hr_bpm"
    case sleepMin = "sleep_min"
    case bodyweightLb = "bodyweight_lb"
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

    public init(type: MetricKind, value: Double, measuredAt: Date, localDate: String) {
        self.type = type
        self.value = value
        self.measuredAt = measuredAt
        self.localDate = localDate
        externalID = Self.externalID(type, localDate)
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
    }
}

/// POST /v1/metrics: up to `limit` metrics from Apple Health.
public struct MetricBatchRecord: Codable, Hashable, Sendable {
    /// The most metrics one request may carry.
    public static let limit = 500

    public var provider: String
    public var metrics: [MetricRecord]

    public init(metrics: [MetricRecord]) {
        provider = "apple_health"
        self.metrics = metrics
    }
}
