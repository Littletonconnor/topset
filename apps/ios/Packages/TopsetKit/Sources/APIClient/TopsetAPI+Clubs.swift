import Contracts
import Foundation

/// The running club routes. Only the lifter's own session reaches them; no AI does.
extension TopsetAPI {
    /// Club invites and the lifter's clubs.
    public func clubs() async throws -> ClubsRecord {
        try await fetch(.getClubs, as: ClubsRecord.self)
    }

    /// Makes a club and invites friends. Throws `APIError.rejected(status: 409, …)` in 3 clubs already.
    public func makeClub(_ spec: ClubSpecRecord) async throws -> ClubRecord {
        try club(try await send(.makeClub(clubId: spec.id), body: spec))
    }

    /// Invites more of the lifter's own friends. Throws `APIError.rejected(status: 409, …)` past 30 people.
    public func inviteToClub(_ id: String, friendIDs: [String]) async throws -> ClubRecord {
        try club(try await send(.inviteToClub(clubId: id), body: ClubInviteRecord(friendIDs: friendIDs)))
    }

    /// Joins. Throws `APIError.rejected(status: 409, …)` in 3 clubs already.
    public func joinClub(_ id: String) async throws -> ClubRecord {
        try club(try await send(.joinClub(clubId: id)))
    }

    /// Says no, silently. A club that is gone counts as done.
    public func declineClub(_ id: String) async throws {
        try await send(.declineClub(clubId: id), alsoAccepting: [404])
    }

    /// Leaves. A club that is gone counts as done.
    public func leaveClub(_ id: String) async throws {
        try await send(.leaveClub(clubId: id), alsoAccepting: [404])
    }

    /// Sets this month's goal. Throws `APIError.rejected(status: 409, …)` when someone else sets it.
    public func setClubGoal(_ id: String, metres: Double) async throws -> ClubRecord {
        try club(try await send(.setClubGoal(clubId: id), body: ClubGoalRecord(goalM: metres)))
    }

    /// Renames. Throws `APIError.rejected(status: 409, …)` when someone else names it.
    public func renameClub(_ id: String, name: String) async throws -> ClubRecord {
        try club(try await send(.renameClub(clubId: id), body: ClubRenameRecord(name: name)))
    }

    /// Ends the club for everyone. Throws `APIError.rejected(status: 409, …)` for anyone but its maker.
    /// A club that is gone counts as done.
    public func deleteClub(_ id: String) async throws {
        try await send(.deleteClub(clubId: id), alsoAccepting: [404])
    }

    private func club(_ data: Data) throws -> ClubRecord {
        try WireFormat.decoder().decode(ClubRecord.self, from: data)
    }
}
