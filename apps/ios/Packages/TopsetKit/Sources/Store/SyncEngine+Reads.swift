import APIClient
import Contracts
import Foundation
import os

/// What a pass reads from the server once the phone's changes are sent.
extension SyncEngine {
    enum Read: String, CaseIterable, Sendable {
        case latest, programs, workouts
        /// What goes with the latest but only now and then: the Home layout on a new
        /// phone, and the lifter's link and friends' pages.
        case layout, aroundFriends
        /// What `latest` reads, a request each, for when that one can't be answered.
        case proposals, connections, reports, home, friends

        static let everyPass: [Read] = [.latest, .programs, .workouts]
        static let besideLatest: [Read] = [.layout, .aroundFriends]
        static let latestApart: [Read] = [.proposals, .connections, .reports, .home, .friends]
    }

    /// Reads everything side by side, so a pass takes as long as its slowest
    /// read instead of all of them in a row; what comes back is still written
    /// one read at a time, on this actor. Each stands alone, so drafts still
    /// arrive when, say, reports fail. False once the server wants a fresh sign-in.
    func readServer(using api: TopsetAPI, now: Date) async -> Bool {
        guard await run(Read.everyPass, using: api, now: now) else { return false }
        guard libraryIsBehind else { return true }
        // Accepted without asking: the AI already says it is in, so the plan has it now too.
        libraryIsBehind = false
        pulledLibraryAt = nil
        return await run([.programs], using: api, now: now)
    }

    private func run(_ reads: [Read], using api: TopsetAPI, now: Date) async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            for read in reads {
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
            case .latest: return try await readLatest(using: api, now: now)
            case .layout: try await pullLayout(using: api, now: now)
            case .aroundFriends: try await pullAroundFriends(using: api, now: now)
            case .proposals: take(try await api.proposals(status: nil))
            case .connections: try await pullConnections(using: api, now: now)
            case .reports: try await pullReports(using: api)
            case .home: try await pullHome(using: api, now: now)
            case .programs: try await pullLibrary(using: api, now: now)
            case .workouts:
                try await pullChanges(using: api, now: now)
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

    /// Everything kept fresh in one request, or in a request each when a server from before it, or one part
    /// that can't be read, would hide the rest. False when the server wants a fresh sign-in.
    private func readLatest(using api: TopsetAPI, now: Date) async throws -> Bool {
        do {
            try await pullLatest(using: api, now: now)
        } catch  where Self.standsApart(error) {
            if !(error is APIError) { Diagnostics.report(error, area: "sync.read-latest") }
            return await run(Read.latestApart, using: api, now: now)
        }
        return await run(Read.besideLatest, using: api, now: now)
    }

    /// Asking part by part could do better: the server answered, but not with all of it.
    private static func standsApart(_ error: any Error) -> Bool {
        switch error {
        case APIError.unauthorized, APIError.unavailable(status: nil): false
        case is APIError, is DecodingError: true
        default: false
        }
    }
}
