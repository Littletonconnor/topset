import Contracts
import Foundation
import SwiftData

/// One day of one Apple Health metric: the day's average HRV or resting heart
/// rate, the night's sleep, or the latest bodyweight. Readiness on Home reads
/// these, and sync sends each one to the server until `sentAt` is set.
@Model
public final class BodyMetric {
    /// "hrv_ms:2026-12-11": one row per metric per day.
    @Attribute(.unique) public var externalID: String
    var kindRaw: String
    public var value: Double
    public var measuredAt: Date
    /// "2026-12-11". Sleep counts toward the day the lifter wakes up.
    public var localDate: String
    public var updatedAt: Date
    /// When the server last took this value; nil while a change waits to be sent.
    public var sentAt: Date?

    public init(_ record: MetricRecord, at date: Date = .now) {
        externalID = record.externalID
        kindRaw = record.type.rawValue
        value = record.value
        measuredAt = record.measuredAt
        localDate = record.localDate
        updatedAt = date
    }

    public var kind: MetricKind? { MetricKind(rawValue: kindRaw) }

    var record: MetricRecord? {
        kind.map { MetricRecord(type: $0, value: value, measuredAt: measuredAt, localDate: localDate) }
    }
}
