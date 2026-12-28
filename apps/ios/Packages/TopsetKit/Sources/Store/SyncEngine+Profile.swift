import APIClient
import Contracts
import Foundation
import SwiftData

/// The lifter's profile, settings, gyms, feedback and AI connections. The phone sends
/// the first three whole when they change; connections only the server makes,
/// so the phone reads them back and sends the lifter's switches and Disconnect.
extension SyncEngine {
    func sendProfile(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        switch entry.kind {
        case .putProfile:
            guard let athlete = fetchOne(Athlete.self, id: entry.recordID) else { return }
            try await api.putProfile(AthleteProfileRecord(athlete: athlete))
        case .putSettings:
            guard let preferences = fetchOne(Preferences.self, id: entry.recordID),
                let record = SettingsRecord(preferences: preferences)
            else { return }
            try await api.putSettings(record)
        case .putGym:
            guard let gym = fetchOne(Gym.self, id: entry.recordID), let record = GymRecord(gym: gym) else { return }
            try await api.putGym(record)
        case .deleteGym:
            guard let id = GymID(rawValue: entry.recordID) else { return }
            try await api.deleteGym(id)
        case .putFeedback:
            // A message the lifter has since cleared from the phone has nothing left to send.
            guard let message = fetchOne(FeedbackMessage.self, id: entry.recordID), let record = message.record
            else { return }
            try await api.putFeedback(record)
        default:
            try await sendConnection(entry, using: api)
        }
    }

    private func sendConnection(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        guard let id = ConnectionID(rawValue: entry.recordID) else { return }
        if entry.kind == .deleteConnection {
            try await api.deleteConnection(id)
            return
        }
        guard let connection = fetchOne(AIConnection.self, id: entry.recordID), connection.isActive else { return }
        try await api.putConnectionPreferences(id, connection.preferencesRecord)
    }

    /// Copies the server's connections to the phone: a new one arrives (and
    /// Connect your AI moves on), and one revoked elsewhere closes. The switches
    /// stay as the lifter set them while a change of theirs is still unsent.
    public func pullConnections(using api: TopsetAPI, now: Date = .now) async throws {
        take(try await api.connections(), now: now)
    }

    func take(_ records: [AIConnectionRecord], now: Date) {
        let local = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<AIConnection>()) } ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }) { first, _ in first }
        let unsent = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<OutboxEntry>()) } ?? [])
                .filter { $0.kind == .putConnection || $0.kind == .deleteConnection }.map(\.recordID))
        for record in records {
            let connection = byID[record.id.rawValue] ?? insertConnection(record)
            connection.update(from: record, keepingSwitches: unsent.contains(record.id.rawValue))
        }
        let live = Set(records.map(\.id.rawValue))
        for connection in local
        where connection.isActive && !live.contains(connection.id) && !unsent.contains(connection.id) {
            connection.revokedAt = now
        }
        save()
    }

    private func insertConnection(_ record: AIConnectionRecord) -> AIConnection {
        let connection = AIConnection(id: record.id.rawValue)
        connection.connectedAt = record.createdAt
        modelContext.insert(connection)
        return connection
    }

    func fetchOne<Model: PersistentModel & Identified>(_ type: Model.Type, id: String) -> Model? {
        let all = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Model>()) } ?? []
        return all.first { $0.id == id }
    }
}

/// The models sync looks up by their contract id.
protocol Identified {
    var id: String { get }
}

extension Athlete: Identified {}
extension Preferences: Identified {}
extension Gym: Identified {}
extension AIConnection: Identified {}
extension FeedbackMessage: Identified {}

extension AIConnection {
    /// The switches as PUT /v1/connections/{id}/preferences takes them.
    var preferencesRecord: ConnectionPreferencesRecord {
        ConnectionPreferencesRecord(
            autoAcceptSessionTweaks: autoAcceptSessionTweaks, saveReports: saveReports, sharesHealth: sharesHealth,
            postsToHome: postsToHome)
    }

    /// Takes the server's copy; the switches too, unless the lifter changed them since.
    func update(from record: AIConnectionRecord, keepingSwitches: Bool) {
        take(record.client, at: \.clientRaw)
        take(record.displayName, at: \.displayName)
        take(record.scopes, at: \.scopesRaw)
        take(record.lastUsedAt, at: \.lastUsedAt)
        take(record.revokedAt, at: \.revokedAt)
        guard !keepingSwitches else { return }
        take(record.preferences.autoAcceptSessionTweaks, at: \.autoAcceptSessionTweaks)
        take(record.preferences.saveReports, at: \.saveReports)
        take(record.preferences.sharesHealth, at: \.sharesHealth)
        take(record.preferences.postsToHome, at: \.postsToHome)
    }
}
