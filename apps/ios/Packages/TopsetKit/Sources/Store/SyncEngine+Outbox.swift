import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Working through the outbox: what goes up together, and what becomes of each
/// change once the server has answered.
extension SyncEngine {
    /// Workouts sent side by side. An import queues years of them, and one at a time each waits out its own trip.
    static let workoutsAtOnce = 4

    /// The changes in the order they go up: workouts a few together, everything else on its own.
    static func batches(of due: [OutboxEntry]) -> [[OutboxEntry]] {
        due.reduce(into: []) { batches, entry in
            if entry.kind == .putSession, let last = batches.last, last.count < workoutsAtOnce,
                last.allSatisfy({ $0.kind == .putSession })
            {
                batches[batches.count - 1].append(entry)
            } else {
                batches.append([entry])
            }
        }
    }

    /// Sends one batch, and answers why each change that didn't go through didn't, by its key.
    func send(_ batch: [OutboxEntry], using api: TopsetAPI, athleteID: AthleteID, now: Date) async
        -> [String: any Error]
    {
        if batch.count == 1, let entry = batch.first {
            let key = entry.key
            let failure = await Self.failure {
                try await self.send(entry, using: api, athleteID: athleteID, now: now)
            }
            return failure.map { [key: $0] } ?? [:]
        }
        let workouts = batch.map { (key: $0.key, id: $0.recordID) }
        return await withTaskGroup(of: (String, (any Error)?).self) { group in
            for (key, id) in workouts {
                group.addTask {
                    let failure = await Self.failure {
                        try await self.sendWorkout(id, using: api, athleteID: athleteID, now: now)
                    }
                    return (key, failure)
                }
            }
            var failures: [String: any Error] = [:]
            for await (key, error) in group { failures[key] = error }
            return failures
        }
    }

    /// Why `work` failed, or nil when it went through.
    private static func failure(of work: () async throws -> Void) async -> (any Error)? {
        var failure: (any Error)?
        do {
            try await work()
        } catch {
            failure = error
        }
        return failure
    }

    /// Leaves a change that failed for later, longer each time it does.
    func postpone(_ entry: OutboxEntry, after error: any Error, now: Date) {
        entry.attempts += 1
        let failure = Outbox.failure(for: error)
        entry.lastError = failure.rawValue
        // A refusal won't change by resending; look again tomorrow in case the server does.
        let wait = failure == .refused ? 86_400 : Outbox.backoff(attempts: entry.attempts, after: failure)
        entry.notBefore = now.addingTimeInterval(wait)
        Self.log.error("Sync of \(entry.key, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        Diagnostics.report(error, area: "sync.\(entry.kind)")
    }

    /// Batches in a row that couldn't reach Topset before the pass gives up. Not the first: one change too big for a
    /// poor signal would then hold back everything behind it.
    static let missesBeforeStopping = 2

    /// Whether nothing in a batch reached Topset.
    static func missed(_ batch: [OutboxEntry], _ failures: [String: any Error]) -> Bool {
        failures.count == batch.count && failures.values.allSatisfy { Outbox.failure(for: $0) == .offline }
    }

    /// Topset can't be reached, so every change waits as long as the ones just tried, which gives the next pass its
    /// time. Through a fresh context, because a tap may have changed an entry while the requests were out.
    func holdBack(until next: Date) {
        let fresh = ModelContext(modelContainer)
        let due = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.notBefore < next })
        for entry in Diagnostics.attempt({ try fresh.fetch(due) }) ?? [] {
            entry.notBefore = next
            entry.lastError = OutboxEntry.Failure.offline.rawValue
        }
        Diagnostics.attempt { try fresh.save() }
    }

    /// Removes the entries the server has accepted, given with the revision each
    /// was sent at, in one save. One a newer change landed on while the request
    /// was out stays, due now, so the newer change is sent too. Reads through a
    /// fresh context, because this actor's own context still holds the entries
    /// as they were before the request.
    func acknowledge(_ accepted: [String: Int]) {
        guard !accepted.isEmpty else { return }
        let fresh = ModelContext(modelContainer)
        let keys = Array(accepted.keys)
        let descriptor = FetchDescriptor<OutboxEntry>(predicate: #Predicate { keys.contains($0.key) })
        for current in Diagnostics.attempt({ try fresh.fetch(descriptor) }) ?? []
        where current.revision == accepted[current.key] {
            fresh.delete(current)
        }
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not clear sent changes: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "sync.acknowledge")
        }
    }
}
