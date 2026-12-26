import Contracts
import Foundation
import SwiftData
import Training

/// Reads of the lifter's body entries for the Body screens: one value a day
/// per measure, the trend Topset computes from them, and the latest weight
/// for calibration. Deleted entries never show.
public enum BodyQuery {
    /// One day's value of one measure, as a screen lists it.
    public struct Day: Hashable, Sendable {
        public var localDate: String
        public var value: Double
        public var measuredAt: Date
        /// False for a reading from Apple Health.
        public var isManual: Bool
        /// The row's key, so a long-press can delete the lifter's own entry.
        public var externalID: String
    }

    /// Every live body entry, newest first: what the Body screen's `@Query` reads.
    public static func entries() -> FetchDescriptor<BodyMetric> {
        let kinds = MetricKind.body.map(\.rawValue)
        return FetchDescriptor(
            predicate: #Predicate { $0.deletedAt == nil && kinds.contains($0.kindRaw) },
            sortBy: [SortDescriptor(\.measuredAt, order: .reverse)])
    }

    /// One measure's live entry on its newest day, for a row that shows only that.
    public static func latest(_ kind: MetricKind) -> FetchDescriptor<BodyMetric> {
        let raw = kind.rawValue
        var descriptor = FetchDescriptor<BodyMetric>(
            predicate: #Predicate { $0.kindRaw == raw && $0.deletedAt == nil },
            sortBy: [
                SortDescriptor(\.localDate, order: .reverse), SortDescriptor(\.measuredAt, order: .reverse),
            ])
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// Live entries of `kinds` measured since `since`, newest first: the
    /// Apple Health screen's recovery readings.
    public static func recent(_ kinds: [MetricKind], since: Date) -> FetchDescriptor<BodyMetric> {
        let raws = kinds.map(\.rawValue)
        return FetchDescriptor(
            predicate: #Predicate { $0.measuredAt >= since && $0.deletedAt == nil && raws.contains($0.kindRaw) },
            sortBy: [SortDescriptor(\.measuredAt, order: .reverse)])
    }

    /// One value a day for `kind`, newest first. When Topset and Apple Health
    /// both have a day, the later reading wins, as on the server.
    public static func days(_ kind: MetricKind, in rows: [BodyMetric]) -> [Day] {
        var byDay: [String: BodyMetric] = [:]
        for row in rows where row.kindRaw == kind.rawValue && row.deletedAt == nil {
            if let kept = byDay[row.localDate], kept.measuredAt >= row.measuredAt { continue }
            byDay[row.localDate] = row
        }
        return byDay.values.sorted { $0.localDate > $1.localDate }.map {
            Day(
                localDate: $0.localDate, value: $0.value, measuredAt: $0.measuredAt, isManual: $0.isManual,
                externalID: $0.externalID)
        }
    }

    /// The trend of one measure from its days: 7-day average, 4-week change, weeks.
    public static func trend(_ days: [Day]) -> BodyTrend? {
        BodyTrend.of(days.map { BodyEntry(localDate: $0.localDate, value: $0.value) })
    }

    /// The measures with at least one live entry, in the Body screen's order.
    public static func logged(in rows: [BodyMetric]) -> [MetricKind] {
        let present = Set(rows.filter { $0.deletedAt == nil }.map(\.kindRaw))
        return MetricKind.body.filter { present.contains($0.rawValue) }
    }

    /// Weigh-ins before `end`, one a day, newest first: the last six weeks', or since `start`.
    static func weighIns(since start: Date? = nil, before end: Date, in context: ModelContext) -> [Day] {
        let first = start ?? end.addingTimeInterval(-42 * 86_400)
        // From the start of its day: a goal set after breakfast counts that morning's weigh-in.
        let rows = Diagnostics.attempt {
            try context.fetch(recent([.bodyweightLb], since: Calendar.current.startOfDay(for: first)))
        }
        return days(.bodyweightLb, in: (rows ?? []).filter { $0.measuredAt <= end })
    }

    /// The latest weigh-in, in pounds, typed or from Apple Health: what a lift
    /// with no history starts from.
    public static func latestBodyweight(in context: ModelContext) -> Double? {
        let kind = MetricKind.bodyweightLb.rawValue
        var descriptor = FetchDescriptor<BodyMetric>(
            predicate: #Predicate { $0.kindRaw == kind && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.measuredAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first?.value
    }

    /// The lifter's bodyweight in pounds: the latest weigh-in, else the one
    /// in their profile. What assisted and weighted bodyweight lifts add to.
    public static func bodyweight(in context: ModelContext) -> Double? {
        if let latest = latestBodyweight(in: context) { return latest }
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first?.bodyweightLb
    }

    /// The row behind a listed day, to delete it.
    public static func row(_ externalID: String, in context: ModelContext) -> BodyMetric? {
        var descriptor = FetchDescriptor<BodyMetric>(predicate: #Predicate { $0.externalID == externalID })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }
}
