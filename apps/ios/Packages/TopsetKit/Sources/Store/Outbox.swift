import APIClient
import Foundation
import SwiftData

/// Records that a workout changed and must reach the server. Called inside the
/// same save as the change, so the two can't come apart.
enum Outbox {
    /// The record id of the one entry that sends Health days.
    static let healthMetrics = "apple_health"

    static func enqueue(_ kind: OutboxEntry.Kind, recordID: String, in context: ModelContext, at date: Date = .now) {
        let key = "\(kind.rawValue):\(recordID)"
        var descriptor = FetchDescriptor<OutboxEntry>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        if let existing = Diagnostics.attempt({ try context.fetch(descriptor) })?.first {
            // A newer change: send it soon, whatever the last attempt said.
            existing.attempts = 0
            existing.notBefore = date
            existing.lastError = nil
            existing.revision += 1
        } else {
            context.insert(OutboxEntry(kind: kind, recordID: recordID, at: date))
        }
        if let superseded = kind.supersedes {
            // Deleting supersedes any pending upload of the same record.
            let putKey = "\(superseded.rawValue):\(recordID)"
            Diagnostics.attempt { try context.delete(model: OutboxEntry.self, where: #Predicate { $0.key == putKey }) }
        }
    }

    /// Drops a change that has not been sent yet, as when it is undone offline.
    /// Returns false when there was nothing left to drop: it was already sent.
    @discardableResult
    static func cancel(_ kind: OutboxEntry.Kind, recordID: String, in context: ModelContext) -> Bool {
        let key = "\(kind.rawValue):\(recordID)"
        let predicate = #Predicate<OutboxEntry> { $0.key == key }
        guard Diagnostics.attempt({ try context.fetchCount(FetchDescriptor(predicate: predicate)) }) ?? 0 > 0 else {
            return false
        }
        Diagnostics.attempt { try context.delete(model: OutboxEntry.self, where: predicate) }
        return true
    }

    /// Why a send failed, in terms of what happens next.
    static func failure(for error: any Error) -> OutboxEntry.Failure {
        switch error {
        case is URLError: .offline
        case APIError.unavailable(status: nil): .offline
        case APIError.rejected: .refused
        default: .busy
        }
    }

    /// True when `error` only means the pass was stopped, as when the app
    /// went to the background or a delete took over: not the change's fault.
    static func isCancellation(_ error: any Error) -> Bool {
        if error is CancellationError { return true }
        return (error as? URLError)?.code == .cancelled
    }

    /// How long to wait before retry number `attempts`: 5 s doubling. At most a minute while Topset can't be
    /// reached, so everything goes up within a minute of it coming back, and 5 when it answered with a fault.
    static func backoff(attempts: Int, after failure: OutboxEntry.Failure) -> TimeInterval {
        min(failure == .offline ? 60 : 300, 5 * pow(2, Double(max(0, attempts - 1))))
    }
}
