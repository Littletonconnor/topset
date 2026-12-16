import Contracts
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The lifter's profile, settings, gyms, AI connections and feedback. The phone holds
/// them and sends each whole when it changes, so the lifter's AI reads the
/// same week, limits, gym and progression rule; it reads connections back,
/// because only the server makes them.
extension TopsetAPI {
    /// The signed-in lifter's profile, or nil before any phone has sent one:
    /// a new lifter, who goes through setup.
    public func profile() async throws -> AthleteProfileRecord? {
        let data = try await send(.getMe, alsoAccepting: [404])
        // A 404 answers `{ "error": ... }`. Anything else must read as a
        // profile, or setup would run again and replace the one on the server.
        if (try? JSONDecoder().decode(NotFound.self, from: data)) != nil { return nil }
        return try WireFormat.decoder().decode(AthleteProfileRecord.self, from: data)
    }

    /// Creates or replaces the signed-in lifter's profile. Idempotent.
    public func putProfile(_ profile: AthleteProfileRecord) async throws {
        try await send(.putMe, body: profile)
    }

    /// The lifter's settings, or nil before any phone has sent them.
    public func settings() async throws -> SettingsRecord? {
        let data = try await send(.getSettings, alsoAccepting: [404])
        return try? WireFormat.decoder().decode(SettingsRecord.self, from: data)
    }

    /// Deletes the lifter's account: everything the server keeps for them, every
    /// AI connection and their sign-in. Idempotent: a 502 means only the
    /// sign-in is left, and sending it again finishes.
    public func deleteAccount() async throws {
        try await send(.deleteMe)
    }

    /// Ends Topset's Sign in with Apple grant with a fresh code from Apple,
    /// just before `deleteAccount`. A refusal (502) throws; the caller deletes
    /// the account anyway.
    public func revokeAppleSignIn(authorizationCode: String) async throws {
        try await send(.revokeAppleSignIn, body: AppleRevokeBody(authorizationCode: authorizationCode))
    }

    /// Deletes every workout, program, draft, note, report and metric. The
    /// account, settings, gyms and AI connections stay. Idempotent.
    public func deleteAllData() async throws {
        try await send(.deleteMyData)
    }

    /// Creates or replaces the lifter's settings. Idempotent.
    public func putSettings(_ settings: SettingsRecord) async throws {
        try await send(.putSettings, body: settings)
    }

    /// The lifter's gyms, the default first.
    public func gyms() async throws -> [GymRecord] {
        try await fetch(.listGyms, as: GymList.self).gyms
    }

    /// Creates or replaces a gym; one sent as the default takes over. Idempotent.
    public func putGym(_ gym: GymRecord) async throws {
        try await send(.putGym(id: gym.id.rawValue), body: gym)
    }

    /// Deletes a gym. A gym the server never saw counts as deleted.
    public func deleteGym(_ id: GymID) async throws {
        try await send(.deleteGym(id: id.rawValue), alsoAccepting: [404])
    }

    /// Stores one message from Settings › Send feedback. Idempotent: a resend stores nothing new.
    public func putFeedback(_ feedback: FeedbackRecord) async throws {
        try await send(.putFeedback(id: feedback.id.rawValue), body: feedback)
    }

    /// The AIs the lifter has connected and not disconnected.
    public func connections() async throws -> [AIConnectionRecord] {
        try await fetch(.listConnections, as: AIConnectionList.self).connections
    }

    /// Sets one connection's switches. Idempotent.
    public func putConnectionPreferences(_ id: ConnectionID, _ preferences: ConnectionPreferencesRecord) async throws {
        try await send(.putConnectionPreferences(id: id.rawValue), body: preferences)
    }

    /// Disconnects an AI. One the server no longer has counts as disconnected.
    public func deleteConnection(_ id: ConnectionID) async throws {
        try await send(.deleteConnection(id: id.rawValue), alsoAccepting: [404])
    }
}

/// GET /v1/me's answer when there is no lifter yet.
private struct NotFound: Decodable {
    let error: String
}

/// The AI's saved reports.
extension TopsetAPI {
    /// Reports saved after `since`, or every one without it, oldest first.
    public func reports(since: Date?) async throws -> [SavedReportRecord] {
        let query = since.map { [URLQueryItem(name: "since", value: $0.formatted(.iso8601))] } ?? []
        return try await fetch(.listReports, query: query, as: SavedReportList.self).reports
    }
}

/// POST /v1/me/apple-revoke's body.
struct AppleRevokeBody: Encodable {
    let authorizationCode: String

    enum CodingKeys: String, CodingKey {
        case authorizationCode = "authorization_code"
    }
}
