import Contracts
import Foundation
import SwiftData

/// One day of one metric: the day's average HRV or resting heart rate, the
/// night's sleep or the latest body weight from Apple Health, or a body weight
/// or measurement the lifter typed into Topset (`isManual`). Readiness and the
/// Body screen read these, and sync sends each one to the server until
/// `sentAt` is set.
@Model
public final class BodyMetric {
    /// "hrv_ms:2026-12-11": one row per metric per day and source. Typed
    /// entries start "manual:", so the lifter's own value and Health's for the
    /// same day are two rows, as on the server.
    @Attribute(.unique) public var externalID: String
    var kindRaw: String
    public var value: Double
    public var measuredAt: Date
    /// "2026-12-11". Sleep counts toward the day the lifter wakes up.
    public var localDate: String
    public var updatedAt: Date
    /// When the server last took this value; nil while a change waits to be sent.
    public var sentAt: Date?
    /// "manual" for an entry the lifter typed; nil for one read from Apple Health.
    var sourceRaw: String?
    /// When the lifter deleted a typed entry. Kept until the server and Apple
    /// Health have dropped it too; every read skips it.
    public var deletedAt: Date?
    /// When Apple Health last took this typed entry, or its deletion; nil while
    /// one waits. Only weight, waist and body fat go to Health.
    public var healthSyncedAt: Date?

    public init(_ record: MetricRecord, at date: Date = .now) {
        externalID = record.externalID
        kindRaw = record.type.rawValue
        value = record.value
        measuredAt = record.measuredAt
        localDate = record.localDate
        updatedAt = date
    }

    public var kind: MetricKind? { MetricKind(rawValue: kindRaw) }

    /// True for an entry the lifter typed into Topset.
    public var isManual: Bool { sourceRaw == MetricBatchRecord.manual }

    /// The provider sync sends this row under.
    var provider: String { sourceRaw ?? MetricBatchRecord.appleHealth }

    /// "manual:waist_in:2026-12-14": the phone's key for a typed entry.
    static func manualID(_ kind: MetricKind, _ localDate: String) -> String {
        "\(MetricBatchRecord.manual):\(MetricRecord.externalID(kind, localDate))"
    }

    var record: MetricRecord? {
        kind.map {
            MetricRecord(
                type: $0, value: value, measuredAt: measuredAt, localDate: localDate,
                deleted: deletedAt != nil)
        }
    }
}
