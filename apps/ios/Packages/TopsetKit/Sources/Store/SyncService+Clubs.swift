import APIClient
import Contracts
import Foundation
import os

/// The running club steps. Each waits on the server, like starting a
/// challenge, because a club is shared with other people.
extension SyncService {
    /// How a club or Ran with step went.
    public enum StepAnswer: Equatable, Sendable {
        case done
        /// The server said no, and why: 3 clubs already, 30 people, someone else sets the goal, an ask that's gone.
        case refused(String)
        case needsAccount
        case offline
    }

    /// Makes a club and invites friends to it.
    public func makeClub(_ spec: ClubSpecRecord) async -> StepAnswer {
        await clubRequest(area: "clubs.make") { _ = try await $0.makeClub(spec) }
    }

    /// Invites more of the lifter's own friends.
    public func inviteToClub(_ id: String, friendIDs: [String]) async -> StepAnswer {
        await clubRequest(area: "clubs.invite") { _ = try await $0.inviteToClub(id, friendIDs: friendIDs) }
    }

    /// Joins a club the lifter was invited to.
    public func joinClub(_ id: String) async -> StepAnswer {
        await clubRequest(area: "clubs.join") { _ = try await $0.joinClub(id) }
    }

    /// Says no to a club invite; nobody is told.
    public func declineClub(_ id: String) async -> StepAnswer {
        await clubRequest(area: "clubs.decline") { try await $0.declineClub(id) }
    }

    /// Leaves a club; what the lifter ran this month still counts.
    public func leaveClub(_ id: String) async -> StepAnswer {
        await clubRequest(area: "clubs.leave") { try await $0.leaveClub(id) }
    }

    /// Sets this month's goal, in metres.
    public func setClubGoal(_ id: String, metres: Double) async -> StepAnswer {
        await clubRequest(area: "clubs.goal") { _ = try await $0.setClubGoal(id, metres: metres) }
    }

    /// Renames a club.
    public func renameClub(_ id: String, name: String) async -> StepAnswer {
        await clubRequest(area: "clubs.rename") { _ = try await $0.renameClub(id, name: name) }
    }

    /// Ends a club for everyone.
    public func deleteClub(_ id: String) async -> StepAnswer {
        await clubRequest(area: "clubs.delete") { try await $0.deleteClub(id) }
    }

    private func clubRequest(area: StaticString, _ call: @Sendable (TopsetAPI) async throws -> Void) async
        -> StepAnswer
    {
        await stepRequest(area: area) { api in try await self.engine.clubStep(using: api, call) }
    }

    /// Runs one step that waits on the server, and says how it went.
    func stepRequest(area: StaticString, _ step: (TopsetAPI) async throws -> Void) async -> StepAnswer {
        guard let configuration else { return .needsAccount }
        do {
            try await step(try await configuration.interactiveAPI())
            return .done
        } catch APIError.rejected(status: 409, let message), APIError.rejected(status: 404, let message) {
            return .refused(message ?? String(localized: "That can't be done in this group right now."))
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
            return .needsAccount
        } catch AuthError.offline, APIError.unavailable(_), APIError.notHTTP {
            return .offline
        } catch {
            SyncEngine.log.error("Friends step failed: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "\(area)")
            return .offline
        }
    }
}
