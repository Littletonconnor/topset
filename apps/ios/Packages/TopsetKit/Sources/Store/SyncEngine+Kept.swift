import APIClient
import Contracts
import Foundation
import SwiftData

/// What the account keeps that lives in this phone's database and no other
/// route carries: the change log, and which workouts each import brought.
extension SyncEngine {
    private static let changeStart = "change/"
    private static let importStart = "import/"

    static func importKey(_ id: String) -> String { importStart + id }

    /// Every row as it stands, for `KeptValues.changes` to pick the changed ones from.
    func keptRows() -> [KeptItemRecord] {
        let changes = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<ChangeEntry>()) } ?? []
        let imports = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<ImportBatch>()) } ?? []
        return changes.compactMap { Self.item(Self.changeStart + $0.id, KeptChange($0)) }
            + imports.compactMap { batch in
                Self.item(Self.importStart + batch.id, KeptImport(batch, workoutIDs: workouts(broughtBy: batch.id)))
            }
    }

    /// What the account hasn't heard, worked out here so a set logged meanwhile never waits on it.
    /// - Parameter rows: whether to go through the database's rows too, which reads each import's workouts.
    func keptChanges(_ snapshot: KeptValues.Snapshot, rows: Bool) -> [KeptItemRecord] {
        snapshot.changes(and: rows ? keptRows() : [])
    }

    /// Brings back the rows this phone lacks, and an undo made on another phone.
    func takeKept(_ items: [KeptItemRecord]) {
        for item in items {
            if item.key.hasPrefix(Self.changeStart), let change = Self.read(KeptChange.self, from: item) {
                take(change)
            } else if item.key.hasPrefix(Self.importStart) {
                takeImport(item)
            }
        }
        save()
    }

    private func take(_ change: KeptChange) {
        let id = change.id
        let known = FetchDescriptor<ChangeEntry>(predicate: #Predicate { $0.id == id })
        if let entry = Diagnostics.attempt({ try modelContext.fetch(known) })?.first {
            entry.revertedAt = entry.revertedAt ?? change.revertedAt
        } else if let entry = change.entry {
            modelContext.insert(entry)
        }
    }

    private func takeImport(_ item: KeptItemRecord) {
        let id = String(item.key.dropFirst(Self.importStart.count))
        let known = FetchDescriptor<ImportBatch>(predicate: #Predicate { $0.id == id })
        let batch = Diagnostics.attempt { try modelContext.fetch(known) }?.first
        guard let kept = Self.read(KeptImport.self, from: item) else {
            // Undone on another phone; its workouts go with the deletes sync reads.
            if item.value == nil, let batch { modelContext.delete(batch) }
            return
        }
        if batch == nil { modelContext.insert(ImportBatch(kept)) }
        // Those still on their way back are linked once the restore is done.
        let ids = kept.workoutIDs
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { ids.contains($0.id) && $0.importID == nil })
        for workout in Diagnostics.attempt({ try modelContext.fetch(descriptor) }) ?? [] { workout.importID = id }
    }

    private func workouts(broughtBy batchID: String) -> [String] {
        let id: String? = batchID
        let descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.importID == id })
        return (Diagnostics.attempt { try modelContext.fetch(descriptor) } ?? []).map(\.id).sorted()
    }

    private static func item(_ key: String, _ value: some Encodable) -> KeptItemRecord? {
        let data = Diagnostics.attempt { try WireFormat.encoder().encode(value) }
        return data.map { KeptItemRecord(key: key, value: String(decoding: $0, as: UTF8.self)) }
    }

    private static func read<Value: Decodable>(_ type: Value.Type, from item: KeptItemRecord) -> Value? {
        item.value.flatMap { text in
            Diagnostics.attempt { try WireFormat.decoder().decode(Value.self, from: Data(text.utf8)) }
        }
    }

    /// Brings back body weight, measurements and Health days this phone lacks.
    /// Health may still have its own; the same day is the same row, so nothing doubles.
    func restoreMetrics(using api: TopsetAPI, now: Date = .now) async throws {
        let stored = try await api.metrics()
        let known = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<BodyMetric>()) } ?? []).map(\.externalID))
        var restored = 0
        for item in stored {
            guard let metric = item.metric else { continue }
            let typed = item.provider == MetricBatchRecord.manual
            let id = typed ? BodyMetric.manualID(metric.type, metric.localDate) : metric.externalID
            guard !known.contains(id) else { continue }
            let row = BodyMetric(metric, at: now)
            row.externalID = id
            row.sentAt = now
            if typed {
                row.sourceRaw = MetricBatchRecord.manual
                // Health took it when it was typed.
                row.healthSyncedAt = now
            }
            modelContext.insert(row)
            restored += 1
        }
        save()
        Diagnostics.note("body metrics restored", area: "sync", ["days": .int(restored)])
    }
}

/// A line of the change log as the account keeps it.
private struct KeptChange: Codable {
    var id: String
    var at: Date
    var actorName: String
    var action: String
    var title: String
    var detail: String
    var programID: String?
    var proposalID: String?
    var beforeVersion: Int?
    var afterVersion: Int?
    var replacedProgramID: String?
    var overrideID: String?
    var revertedAt: Date?
    var revertOf: String?

    init(_ entry: ChangeEntry) {
        id = entry.id
        at = entry.at
        actorName = entry.actorName
        action = entry.actionRaw
        title = entry.title
        detail = entry.detail
        programID = entry.programID
        proposalID = entry.proposalID
        beforeVersion = entry.beforeVersion
        afterVersion = entry.afterVersion
        replacedProgramID = entry.replacedProgramID
        overrideID = entry.overrideID
        revertedAt = entry.revertedAt
        revertOf = entry.revertOf
    }

    /// Nil for an action this version doesn't know.
    var entry: ChangeEntry? {
        guard let action = ChangeEntry.Action(rawValue: action) else { return nil }
        let entry = ChangeEntry(
            action: action, actorName: actorName, title: title, detail: detail, programID: programID,
            proposalID: proposalID, beforeVersion: beforeVersion, afterVersion: afterVersion, at: at)
        entry.id = id
        entry.replacedProgramID = replacedProgramID
        entry.overrideID = overrideID
        entry.revertedAt = revertedAt
        entry.revertOf = revertOf
        // The server heard of it with its program, before it was kept here.
        entry.sentAt = at
        return entry
    }
}
