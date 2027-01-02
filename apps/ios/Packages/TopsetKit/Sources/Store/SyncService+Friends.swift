import APIClient
import Contracts
import Foundation
import os

/// The Friends steps that need the server there and then: opening someone's
/// link, adding them, a new link, and refreshing a friend's page. Everything
/// else the Friends screens do goes through `FriendsBook` and the outbox.
extension SyncService {
    /// What opening a friend link found.
    public enum InviteLookup: Equatable, Sendable {
        case found(FriendInviteRecord)
        /// No such link, or it was replaced.
        case dead
        /// Adding a friend needs a Topset account.
        case needsAccount
        case offline
    }

    /// How a Friends request went.
    enum FriendsOutcome<Value: Sendable>: Sendable {
        case done(Value)
        /// 404: no such link, or no longer friends.
        case gone
        case needsAccount
        /// No connection.
        case offline
        /// The server answered with a fault of its own, or crash reporting now has the failure.
        case failed
    }

    /// Who a link belongs to, for "Add Sam as a friend?".
    public func friendInvite(code: String) async -> InviteLookup {
        if let staged = ScreenTour.invite { return staged }
        return switch await friendsRequest(area: "friends.invite", { try await $0.friendInvite(code: code) }) {
        case .done(let invite): .found(invite)
        case .gone: .dead
        case .needsAccount: .needsAccount
        case .offline, .failed: .offline
        }
    }

    /// Adds the link's owner as a friend and reads the tab, so the Friends tab
    /// appears with them on it. Nil when it could not reach the server or the
    /// server refused.
    public func acceptFriend(code: String, now: Date = .now) async -> FriendRecord? {
        let outcome = await friendsRequest(area: "friends.accept") { api in
            try await self.engine.acceptFriend(code: code, using: api, now: now)
        }
        guard case .done(let friend) = outcome else { return nil }
        Diagnostics.note("Friend added", area: "friends")
        return friend
    }

    /// Reads a friend's page into the phone. The page shows the last copy
    /// meanwhile; one that is gone is dropped by the next pass.
    public func refreshFriend(_ id: String, now: Date = .now) async {
        _ = await friendsRequest(area: "friends.page") { api in
            try await self.engine.pullFriendPage(id, using: api, now: now)
        }
    }

    /// Reads a friend's list of friends and the photos on it into the phone.
    public func refreshFriends(of id: String, now: Date = .now) async {
        _ = await friendsRequest(area: "friends.of-friend") { api in
            // The page was usually read a moment ago, when it opened, so its photos can start at once.
            try await self.engine.pullPhotos(ofFriendsOf: id, using: api)
            try await self.engine.pullFriendPage(id, using: api, now: now)
            try await self.engine.pullPhotos(ofFriendsOf: id, using: api)
        }
    }

    /// Reads the leaderboard into the phone; the page shows the last copy meanwhile.
    public func refreshLeaderboard() async {
        _ = await friendsRequest(area: "friends.leaderboard") { api in
            try await self.engine.pullLeaderboard(using: api)
        }
    }

    /// Reads how many lifters there are and their names into the phone; the page shows the last copy meanwhile.
    public func refreshPeople() async {
        _ = await friendsRequest(area: "friends.people") { api in
            try await self.engine.pullPeople(using: api, now: .now)
        }
    }

    /// Reads the challenges that start themselves into the phone; their pages show the last copy meanwhile.
    public func refreshAutomatic() async {
        _ = await friendsRequest(area: "friends.automatic") { api in
            try await self.engine.pullAutomatic(using: api)
        }
    }

    /// Reads friends' last 6 months on a lift into the phone, when there is a friend to show.
    public func refreshFriendLifts(
        _ exerciseID: String, friendID: String, now: Date = .now
    ) async -> FriendLiftsRead {
        let outcome = await friendsRequest(area: "friends.lifts") { api in
            try await self.engine.pullFriendLifts(exerciseID, friendID: friendID, using: api, now: now)
        }
        return switch outcome {
        case .done: .done
        case .needsAccount: .needsAccount
        case .offline: .offline
        case .gone, .failed: .failed
        }
    }

    /// The lifter's link, made the first time Add friends opens.
    public func loadFriendLink() async {
        _ = await friendsRequest(area: "friends.link") { api in try await self.engine.pullFriendLink(using: api) }
    }

    /// A new link; anyone holding the old one can no longer add the lifter.
    public func replaceFriendLink() async -> Bool {
        let outcome = await friendsRequest(area: "friends.link") { api in
            try await self.engine.replaceFriendLink(using: api)
        }
        if case .done = outcome { return true }
        return false
    }

    /// How starting or joining a challenge went.
    public enum ChallengeAnswer: Equatable, Sendable {
        case done(ChallengeRecord)
        /// The server said no, and why: a running one of this kind, a lift not trained, an invite that ran out.
        case refused(String)
        case needsAccount
        case offline
    }

    /// Invites friends to a challenge.
    public func startChallenge(_ spec: ChallengeSpecRecord) async -> ChallengeAnswer {
        await challengeRequest(area: "challenges.start") { api in
            try await self.engine.startChallenge(spec, using: api)
        }
    }

    /// Joins a challenge the lifter was invited to.
    public func acceptChallenge(_ id: String) async -> ChallengeAnswer {
        await challengeRequest(area: "challenges.accept") { api in
            try await self.engine.acceptChallenge(id, using: api)
        }
    }

    /// Makes the lifter's play in a game: a throw, a call, a match or a letter.
    public func playChallenge(_ id: String, _ play: ChallengePlayRecord) async -> ChallengeAnswer {
        await challengeRequest(area: "challenges.play") { api in
            try await self.engine.playChallenge(id, play, using: api)
        }
    }

    private func challengeRequest(
        area: StaticString, _ call: (TopsetAPI) async throws -> ChallengeRecord
    ) async -> ChallengeAnswer {
        guard let configuration else { return .needsAccount }
        do {
            return .done(try await call(try await configuration.interactiveAPI()))
        } catch APIError.rejected(status: 409, let message), APIError.rejected(status: 404, let message) {
            return .refused(message ?? String(localized: "That challenge can't start right now."))
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
            return .needsAccount
        } catch AuthError.offline, APIError.unavailable(_), APIError.notHTTP {
            return .offline
        } catch {
            SyncEngine.log.error("Challenge request failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "\(area)")
            return .offline
        }
    }

    /// Whether the phone never reached the server, which a server that answered with a fault is not.
    nonisolated static func isOffline(_ error: any Error) -> Bool {
        switch error {
        case AuthError.offline, APIError.unavailable(status: nil): true
        default: false
        }
    }

    func friendsRequest<Value: Sendable>(
        area: StaticString, _ call: (TopsetAPI) async throws -> Value
    ) async -> FriendsOutcome<Value> {
        guard let configuration else { return .needsAccount }
        do {
            let api = try await configuration.interactiveAPI()
            await engine.sendWaitingProfile(using: api, athleteID: configuration.athleteID)
            return .done(try await call(api))
        } catch APIError.rejected(status: 404, _) {
            return .gone
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
            return .needsAccount
        } catch let error where Self.isOffline(error) {
            return .offline
        } catch APIError.unavailable(_), APIError.notHTTP {
            return .failed
        } catch {
            SyncEngine.log.error("Friends request failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "\(area)")
            return .failed
        }
    }
}
