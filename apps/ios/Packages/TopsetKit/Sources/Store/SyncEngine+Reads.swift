import APIClient
import Contracts
import Foundation
import os

/// What a pass reads from the server once the phone's changes are sent.
extension SyncEngine {
    enum Read: String, CaseIterable, Sendable {
        case proposals, connections, reports, home, programs, workouts, friends
    }

    /// Reads everything side by side, so a pass takes as long as its slowest
    /// read instead of all of them in a row; what comes back is still written
    /// one read at a time, on this actor. Each stands alone, so drafts still
    /// arrive when, say, reports fail. False once the server wants a fresh sign-in.
    func readServer(using api: TopsetAPI, now: Date) async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            for read in Read.allCases {
                group.addTask { await self.run(read, using: api, now: now) }
            }
            var signedIn = true
            for await stillSignedIn in group where !stillSignedIn {
                signedIn = false
                group.cancelAll()
            }
            return signedIn
        }
    }

    /// One read. False when the server wants a fresh sign-in.
    private func run(_ read: Read, using api: TopsetAPI, now: Date) async -> Bool {
        do {
            switch read {
            case .proposals: try await pullProposals(using: api)
            case .connections: try await pullConnections(using: api, now: now)
            case .reports: try await pullReports(using: api)
            case .home: try await pullHome(using: api, now: now)
            case .programs: try await pullLibrary(using: api, now: now)
            case .workouts:
                try await pullRecent(using: api, now: now)
                try await pullRunning(using: api, now: now)
            case .friends: try await pullFriends(using: api, now: now)
            }
            return true
        } catch APIError.unauthorized {
            return false
        } catch  where Outbox.isCancellation(error) || Task.isCancelled {
            // Stopped, not failed: the next pass reads it.
            return true
        } catch {
            Self.log.error(
                "Could not read \(read.rawValue, privacy: .public): \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "sync.read-\(read.rawValue)")
            return true
        }
    }
}
