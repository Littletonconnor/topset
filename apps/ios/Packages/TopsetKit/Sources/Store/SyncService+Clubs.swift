import APIClient
import Contracts
import Foundation
import os

/// Leaving a monthly group made before races, and what the Ran with steps
/// share. Each waits on the server, like starting a race, because it is
/// shared with other people.
extension SyncService {
    /// How a club or Ran with step went.
    public enum StepAnswer: Equatable, Sendable {
        case done
        /// The server said no, and why: 3 clubs already, 30 people, someone else sets the goal, an ask that's gone.
        case refused(String)
        case needsAccount
        case offline
    }

    /// Leaves a club; what the lifter ran this month still counts.
    public func leaveClub(_ id: String) async -> StepAnswer {
        await clubRequest(area: "clubs.leave") { try await $0.leaveClub(id) }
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
