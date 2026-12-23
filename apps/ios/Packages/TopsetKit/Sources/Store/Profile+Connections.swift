import Foundation
import SwiftData

/// AI connections: listing them, the one-time auto-accept offer, and Disconnect.
extension Profile {
    /// Connected AI apps, oldest first; disconnected ones are left out.
    public func connections() -> [AIConnection] {
        let descriptor = FetchDescriptor<AIConnection>(
            predicate: #Predicate { $0.revokedAt == nil },
            sortBy: [SortDescriptor(\.connectedAt)]
        )
        return Diagnostics.attempt { try context.fetch(descriptor) } ?? []
    }

    /// Whether any AI is connected, counted without loading them.
    public var hasConnection: Bool {
        let connected = FetchDescriptor<AIConnection>(predicate: #Predicate { $0.revokedAt == nil })
        return (Diagnostics.attempt { try context.fetchCount(connected) } ?? 0) > 0
    }

    /// Records the answer to the one-time auto-accept offer.
    public func answerAutoAcceptOffer(_ accept: Bool, for connection: AIConnection) {
        connection.autoAcceptSessionTweaks = accept
        connection.offeredAutoAccept = true
        save()
    }

    /// Disconnects an AI. What it did stays attributed to it.
    public func disconnect(_ connection: AIConnection, at date: Date = .now) {
        connection.revokedAt = date
        connection.autoAcceptSessionTweaks = false
        save()
    }
}
