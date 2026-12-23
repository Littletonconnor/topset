import Contracts
import Foundation
import SwiftData
import os

/// Every body entry a lifter types or deletes. Each method writes to the
/// phone's database on the main actor and returns at once; the Body screen
/// updates from that write, and the entry joins the outbox for the server and
/// waits for Apple Health (RFC 0008, part 1).
@MainActor
public struct BodyLog {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "body-log")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// Saves the day's value for one measure: weight in pounds, lengths in
    /// inches, body fat in percent. Typing the same day again replaces it.
    @discardableResult
    public func record(_ kind: MetricKind, value: Double, at date: Date = .now, now: Date = .now) -> BodyMetric? {
        guard value.isFinite, value > 0 else { return nil }
        let day = LocalDate.string(for: date)
        let id = BodyMetric.manualID(kind, day)
        let row: BodyMetric
        if let existing = Self.row(id, in: context) {
            row = existing
            row.value = value
            row.measuredAt = date
        } else {
            row = BodyMetric(MetricRecord(type: kind, value: value, measuredAt: date, localDate: day), at: now)
            row.externalID = id
            row.sourceRaw = MetricBatchRecord.manual
            context.insert(row)
        }
        row.deletedAt = nil
        changed(row, at: now)
        Diagnostics.note("body logged", area: "body", ["measure": .name(kind.rawValue)])
        return row
    }

    /// Deletes an entry the lifter typed. One read from Apple Health stays:
    /// it is deleted in the Health app.
    public func delete(_ row: BodyMetric, now: Date = .now) {
        guard row.isManual, row.deletedAt == nil else { return }
        row.deletedAt = now
        changed(row, at: now)
    }

    /// Puts back an entry deleted a moment ago (the toast's Undo), on the
    /// server and in Apple Health too.
    public func restore(_ row: BodyMetric, now: Date = .now) {
        guard row.isManual, row.deletedAt != nil else { return }
        row.deletedAt = nil
        changed(row, at: now)
    }

    /// Typed entries Apple Health has not taken yet, deletions included, for
    /// the measures Health stores.
    public func awaitingHealth() -> [BodyMetric] {
        let manual = MetricBatchRecord.manual
        let kinds = Self.healthKinds.map(\.rawValue)
        let descriptor = FetchDescriptor<BodyMetric>(
            predicate: #Predicate {
                $0.sourceRaw == manual && $0.healthSyncedAt == nil && kinds.contains($0.kindRaw)
            },
            sortBy: [SortDescriptor(\.measuredAt)])
        return Diagnostics.attempt { try context.fetch(descriptor) } ?? []
    }

    /// Records that Apple Health has the entry, or has dropped a deleted one.
    public func recordHealthSync(_ row: BodyMetric, at date: Date = .now) {
        row.healthSyncedAt = date
        save()
    }

    /// The measures Apple Health has a type for; the rest stay in Topset.
    public static let healthKinds: [MetricKind] = [.bodyweightLb, .waistIn, .bodyFatPct]

    private static func row(_ id: String, in context: ModelContext) -> BodyMetric? {
        var descriptor = FetchDescriptor<BodyMetric>(predicate: #Predicate { $0.externalID == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    private func changed(_ row: BodyMetric, at date: Date) {
        row.updatedAt = date
        row.sentAt = nil
        row.healthSyncedAt = nil
        Outbox.enqueue(.putMetrics, recordID: Outbox.healthMetrics, in: context, at: date)
        save()
    }

    private func save() {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save a body entry: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "body-log.save")
        }
    }
}
