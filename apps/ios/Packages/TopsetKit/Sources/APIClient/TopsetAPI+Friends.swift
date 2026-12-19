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

    public func reportFriend(_ id: String, report: FriendReportRecord) async throws {
        try await send(.reportFriend(id: id), body: report)
    }

    /// A workout that is no longer there to cheer answers 404, which counts as done.
    public func cheer(friend id: String, session: String) async throws {
        try await send(.cheerWorkout(id: id, sessionId: session), alsoAccepting: [404])
    }

    public func uncheer(friend id: String, session: String) async throws {
        try await send(.uncheerWorkout(id: id, sessionId: session))
    }
}
