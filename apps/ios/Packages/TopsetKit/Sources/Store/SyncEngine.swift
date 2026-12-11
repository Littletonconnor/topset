import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Sends the outbox to the API, oldest first, on its own database context so
/// the main thread never waits on a request or a fetch (RFC 0008, part 4).
@ModelActor
public actor SyncEngine {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "sync")

    /// What one pass managed.
    public enum Outcome: Sendable, Equatable {
        /// Everything due was sent; `remaining` entries wait for their retry time.
        case sent(count: Int, remaining: Int)
        /// The server wants a fresh sign-in; nothing more is tried until then.
        case needsSignIn
    }

    /// Sends every entry that is due. Stops at the first sign-in problem.
    public func drain(using api: TopsetAPI, athleteID: AthleteID, now: Date = .now) async -> Outcome {
        let due = (try? modelContext.fetch(FetchDescriptor<OutboxEntry>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        var sent = 0
        for entry in due where entry.notBefore <= now {
            let key = entry.key
            let revision = entry.revision
            do {
                try await send(entry, using: api, athleteID: athleteID)
                acknowledge(key: key, revision: revision)
                sent += 1
            } catch APIError.unauthorized {
                save()
                return .needsSignIn
            } catch {
                entry.attempts += 1
                entry.lastError = String(describing: error)
                let retryable = (error as? APIError)?.isRetryable ?? true
                // A refusal won't change by resending; look again tomorrow in case the server does.
                let wait = retryable ? Outbox.backoff(attempts: entry.attempts) : 86_400
                entry.notBefore = now.addingTimeInterval(wait)
                Self.log.error(
                    "Sync of \(entry.key, privacy: .public) failed: \(entry.lastError ?? "", privacy: .public)")
            }
        }
        do {
            try await pullProposals(using: api)
        } catch APIError.unauthorized {
            save()
            return .needsSignIn
        } catch {
            Self.log.error("Could not read proposals: \(String(describing: error), privacy: .public)")
        }
        save()
        let remaining = (try? modelContext.fetchCount(FetchDescriptor<OutboxEntry>())) ?? 0
        return .sent(count: sent, remaining: remaining)
    }

    private func send(_ entry: OutboxEntry, using api: TopsetAPI, athleteID: AthleteID) async throws {
        switch entry.kind {
        case .putSession:
            let id = entry.recordID
            var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            // A workout deleted since it was queued has nothing left to send.
            guard let workout = try modelContext.fetch(descriptor).first,
                let record = SessionRecord(workout: workout, athleteID: athleteID)
            else { return }
            try await api.putSession(record)
        case .deleteSession:
            guard let id = SessionID(rawValue: entry.recordID) else { return }
            try await api.deleteSession(id)
        case .acceptProposal:
            guard let id = ProposalID(rawValue: entry.recordID) else { return }
            try await api.acceptProposal(id)
        case .rejectProposal:
            guard let id = ProposalID(rawValue: entry.recordID) else { return }
            try await api.rejectProposal(id)
            markRejectionSent(entry.recordID)
        case .putMetrics:
            try await sendMetrics(using: api)
        }
    }

    /// Sends every unsent Health day in batches the API accepts, marking each
    /// batch sent as it lands. A day that changed while its batch was out
    /// stays unsent, so its newer value goes next time.
    private func sendMetrics(using api: TopsetAPI) async throws {
        let unsent = (try? modelContext.fetch(MetricQuery.unsent())) ?? []
        var start = 0
        while start < unsent.count {
            let batch = Array(unsent[start..<min(start + MetricBatchRecord.limit, unsent.count)])
            let sent = Dictionary(batch.map { ($0.externalID, $0.updatedAt) }, uniquingKeysWith: { first, _ in first })
            try await api.saveMetrics(MetricBatchRecord(metrics: batch.compactMap(\.record)))
            markSent(sent)
            start += MetricBatchRecord.limit
        }
    }

    /// Stamps the days the server took, reading through a fresh context like
    /// `acknowledge`, so a change made meanwhile is seen and kept unsent.
    private func markSent(_ sent: [String: Date]) {
        let fresh = ModelContext(modelContainer)
        let ids = Array(sent.keys)
        let rows =
            (try? fresh.fetch(FetchDescriptor<BodyMetric>(predicate: #Predicate { ids.contains($0.externalID) }))) ?? []
        let now = Date.now
        for row in rows where sent[row.externalID] == row.updatedAt {
            row.sentAt = now
        }
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not mark Health days sent: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// The server now holds the rejection, so the phone stops offering Undo on it.
    private func markRejectionSent(_ proposalID: String) {
        let action = ChangeEntry.Action.proposalRejected.rawValue
        let entries = try? modelContext.fetch(
            FetchDescriptor<ChangeEntry>(
                predicate: #Predicate { $0.proposalID == proposalID && $0.actionRaw == action && $0.sentAt == nil }))
        for entry in entries ?? [] {
            entry.sentAt = .now
        }
    }

    /// Copies the server's drafts to the phone: new ones arrive, and ones the
    /// AI withdrew or that expired close. A draft the lifter decided on this
    /// phone keeps that decision until the server has heard it.
    func pullProposals(using api: TopsetAPI) async throws {
        let records = try await api.proposals(status: nil)
        let local = (try? modelContext.fetch(FetchDescriptor<Proposal>())) ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for record in records {
            guard let existing = byID[record.id.rawValue] else {
                modelContext.insert(Proposal(record))
                continue
            }
            guard existing.decidedAt == nil || record.status != .pending else { continue }
            existing.update(from: record)
        }
    }

    /// Removes an entry the server has accepted, unless a newer change landed
    /// on it while the request was out: then it stays, due now, so the newer
    /// change is sent too. Reads through a fresh context, because this actor's
    /// own context still holds the entry as it was before the request.
    private func acknowledge(key: String, revision: Int) {
        let fresh = ModelContext(modelContainer)
        var descriptor = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        guard let current = try? fresh.fetch(descriptor).first, current.revision == revision else { return }
        fresh.delete(current)
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not clear a sent change: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            Self.log.error("Could not save the outbox: \(error.localizedDescription, privacy: .public)")
        }
    }
}
