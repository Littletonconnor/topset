import Foundation
import SwiftData
import os

/// What still waits in the outbox, and Sync now's retry of all of it.
extension SyncEngine {
    func waitingCount() -> Int {
        Diagnostics.attempt { try ModelContext(modelContainer).fetchCount(FetchDescriptor<OutboxEntry>()) } ?? 0
    }

    /// What still waits after a pass.
    public struct Waiting: Sendable, Equatable {
        /// When the soonest change is due, so the next pass runs then rather
        /// than a fixed minute later. Nil when nothing waits.
        public var nextAttempt: Date?
        /// The worst reason a waiting change last failed.
        public var trouble: OutboxEntry.Failure?
    }

    public func waiting() -> Waiting {
        let entries =
            Diagnostics.attempt { try ModelContext(modelContainer).fetch(FetchDescriptor<OutboxEntry>()) } ?? []
        return Waiting(nextAttempt: entries.map(\.notBefore).min(), trouble: entries.compactMap(\.failure).max())
    }

    /// Makes every waiting change due now, refused ones too, for Sync now.
    /// What a change last failed with stays until the next try says otherwise.
    public func makeAllDue(now: Date = .now) {
        pulledFriendDetailsAt = nil
        heldParts = nil
        makeDue(now: now) { _ in true }
    }

    /// The connection is back: makes what waited for it due now. What the server refused keeps waiting for its day.
    func makeUnsentDue(now: Date = .now) {
        makeDue(now: now) { $0.failure != .refused }
    }

    private func makeDue(now: Date, where matches: (OutboxEntry) -> Bool) {
        let fresh = ModelContext(modelContainer)
        for entry in Diagnostics.attempt({ try fresh.fetch(FetchDescriptor<OutboxEntry>()) }) ?? []
        where entry.notBefore > now && matches(entry) {
            entry.notBefore = now
        }
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not retry the outbox: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "sync.retry")
        }
    }
}
