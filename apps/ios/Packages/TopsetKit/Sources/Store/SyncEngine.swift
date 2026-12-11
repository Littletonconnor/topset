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
