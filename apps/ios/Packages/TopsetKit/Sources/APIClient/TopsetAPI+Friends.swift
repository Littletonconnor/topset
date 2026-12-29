import Contracts
import Foundation

/// The Friends routes. Only the lifter's own session reaches them; no AI does.
extension TopsetAPI {
    /// The Friends tab: this week, latest workouts and strength boards.
    public func friends() async throws -> FriendsTabRecord {
        try await fetch(.getFriends, as: FriendsTabRecord.self)
    }

    /// A friend's page. Throws `APIError.rejected(status: 404, …)` once they are no longer a friend.
    public func friend(_ id: String) async throws -> FriendPageRecord {
        try await fetch(.getFriend(id: id), as: FriendPageRecord.self)
    }

    /// Each friend's last 6 months on one lift; weights only from friends who share them.
    public func friendLifts(_ exerciseID: String, friendID: String) async throws -> FriendLiftsRecord {
        try await fetch(
            .getFriendLifts(exerciseId: exerciseID), query: [URLQueryItem(name: "friend_id", value: friendID)],
            as: FriendLiftsRecord.self)
    }

    /// The lifter's friend link, made the first time they ask.
    public func friendLink() async throws -> FriendLinkRecord {
        try await fetch(.getFriendLink, as: FriendLinkRecord.self)
    }

    /// A new link; the old one stops working.
    public func replaceFriendLink() async throws -> FriendLinkRecord {
        try WireFormat.decoder().decode(FriendLinkRecord.self, from: try await send(.replaceFriendLink))
    }

    /// Who a link belongs to, for "Add Sam as a friend?".
    public func friendInvite(code: String) async throws -> FriendInviteRecord {
        try await fetch(.getFriendInvite(code: code), as: FriendInviteRecord.self)
    }

    /// Adds the link's owner as a friend, both ways.
    public func acceptFriendInvite(code: String) async throws -> FriendRecord {
        try WireFormat.decoder().decode(FriendRecord.self, from: try await send(.acceptFriendInvite(code: code)))
    }

    public func friendSharing() async throws -> FriendSharingRecord {
        try await fetch(.getFriendSharing, as: FriendSharingRecord.self)
    }

    public func putFriendSharing(_ sharing: FriendSharingRecord) async throws {
        try await send(.putFriendSharing, body: sharing)
    }

    public func removeFriend(_ id: String) async throws {
        try await send(.removeFriend(id: id))
    }

    public func blockFriend(_ id: String) async throws {
        try await send(.blockFriend(id: id))
    }

    public func unblockFriend(_ id: String) async throws {
        try await send(.unblockFriend(id: id))
    }

    public func reportFriend(_ id: String, report: FriendReportRecord) async throws {
        try await send(.reportFriend(id: id), body: report)
    }
}

/// The same program run with friends.
extension TopsetAPI {
    /// Makes a link to one of the lifter's programs, under the code the phone chose. Idempotent.
    public func putProgramLink(_ programID: ProgramID, code: String) async throws {
        try await send(.putProgramLink(id: programID.rawValue, code: code))
    }

    /// Stops running a program with friends and ends its links. The program stays.
    public func leaveProgramFriends(_ programID: ProgramID) async throws {
        try await send(.leaveProgramFriends(id: programID.rawValue))
    }

    /// The program behind a friend's link. Throws `APIError.rejected(status: 404, …)` once it no longer works.
    public func sharedProgram(code: String) async throws -> SharedProgramRecord {
        try await fetch(.getSharedProgram(code: code), as: SharedProgramRecord.self)
    }

    /// Runs the lifter's own copy together with the sender, and makes them friends. Idempotent.
    public func joinSharedProgram(code: String, programID: ProgramID) async throws {
        try await send(.joinSharedProgram(code: code), body: ProgramJoinRecord(programID: programID.rawValue))
    }
}
