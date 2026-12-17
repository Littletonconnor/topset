import APIClient
import Contracts
import Foundation
import Observation
import SwiftData
import os

/// Where the app syncs to and as whom. Until the lifter signs in there is
/// none, and the outbox simply keeps every change on the phone, ready to send.
public struct SyncConfiguration: Sendable {
    public var baseURL: URL
    /// Hands out a fresh access token for each pass.
    public var account: AccountSession
    public var athleteID: AthleteID

    public init(baseURL: URL, account: AccountSession, athleteID: AthleteID) {
        self.baseURL = baseURL
        self.account = account
        self.athleteID = athleteID
    }

    /// The API, signed in with a token good for at least another minute.
    func api() async throws(AuthError) -> TopsetAPI {
        TopsetAPI(baseURL: baseURL, token: try await account.accessToken())
    }
}

/// Runs sync in the background after changes, and says how it is going.
/// Screens never wait on it: it only reads the outbox the store already wrote.
@MainActor
@Observable
public final class SyncService {
    public enum Status: Equatable, Sendable {
        /// No Topset account on this phone yet; changes stay queued.
        case waitingForAccount
        case upToDate
        case pending(Int)
        case needsSignIn
    }

    public internal(set) var status: Status = .waitingForAccount
    /// When the last pass left nothing waiting, for "Synced just now".
    public private(set) var syncedAt: Date?
    /// The worst reason a waiting change last failed, or nil when none has.
    public private(set) var trouble: OutboxEntry.Failure?
    /// True while a pass is sending or reading, for Sync now's label.
    public private(set) var isSyncing = false
    /// Workouts back so far while an account's history restores; nil when none is restoring.
    public internal(set) var restoredSoFar: Int?
    public var configuration: SyncConfiguration? {
        didSet {
            schedule()
            restoreHistory()
        }
    }

    let engine: SyncEngine
    let container: ModelContainer
    let defaults: UserDefaults
    var restoring: Task<Void, Never>?
    private var pass: Task<Void, Never>?
    /// Counts passes, so a finished one clears `pass` only if no newer one replaced it.
    private var passes = 0
    /// A change landed while a pass was out: run another as soon as it ends.
    private var again = false
    /// The pass now waiting was started straight after the last one, for `again`.
    private var chained = false

    public init(container: ModelContainer, configuration: SyncConfiguration? = nil, defaults: UserDefaults = .standard)
    {
        engine = SyncEngine(modelContainer: container)
        self.container = container
        self.defaults = defaults
        self.configuration = configuration
    }

    /// Asks for a sync pass soon. Calls in quick succession share one pass, so
    /// a burst of logged sets becomes one request. A pass already sending is
    /// never cut short, because a request stopped halfway proves nothing about
    /// the change: another pass follows it instead.
    public func schedule(after delay: Duration = .seconds(2)) {
        guard let configuration else {
            status = .waitingForAccount
            return
        }
        if isSyncing {
            again = true
            return
        }
        pass?.cancel()
        passes += 1
        let number = passes
        pass = Task { [engine] in
            defer { if self.passes == number { self.pass = nil } }
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self.isSyncing = true
            let api: TopsetAPI
            do throws(AuthError) {
                api = try await configuration.api()
            } catch {
                self.isSyncing = false
                self.record(error)
                return
            }
            let outcome = await engine.drain(using: api, athleteID: configuration.athleteID)
            // Workouts from another phone or the lifter's AI count toward each lift's next target.
            let arrived = await engine.takePulledLifts()
            if !arrived.isEmpty { await self.rebuildStats(for: arrived) }
            let waiting = await engine.waiting()
            self.isSyncing = false
            self.record(outcome, waiting: waiting, stopped: Task.isCancelled)
        }
    }

    /// Tries every waiting change again now, refused ones too, and reads the
    /// server. Returns when the pass is done.
    public func syncNow() async {
        guard configuration != nil else { return }
        await engine.makeAllDue()
        schedule(after: .zero)
        await finishPasses()
    }

    /// Runs a pass now and returns when it is done, for leaving the app.
    public func flush() async {
        schedule(after: .zero)
        await finishPasses()
    }

    /// Stops syncing, as signing out does: no pass starts until the next
    /// sign-in, the running one is waited for so nothing writes to rows about
    /// to be deleted, and the status forgets the account.
    public func stop() async {
        configuration = nil
        await stopRestoring()
        await stopPass()
        status = .waitingForAccount
        syncedAt = nil
        trouble = nil
    }

    /// Cancels the running pass and waits for it to end. A pass stopped this
    /// way schedules no other.
    private func stopPass() async {
        let running = pass
        running?.cancel()
        await running?.value
    }

    /// Waits for the running pass and any pass it asked for after it.
    private func finishPasses() async {
        for _ in 0..<3 {
            guard let current = pass else { return }
            await current.value
            // A retry waiting for its time is not this pass's business; one asked for meanwhile is.
            guard chained else { return }
        }
    }

    /// Runs a sync pass now and then every `interval` for as long as the
    /// calling task runs, so a draft an AI sends while the app is open shows
    /// up without a relaunch. Run it from a `.task` tied to the app being
    /// active, which ends it when the app goes to the background.
    public func keepFresh(every interval: Duration = .seconds(60)) async {
        schedule(after: .zero)
        restoreHistory()
        while !Task.isCancelled {
            try? await Task.sleep(for: interval)
            // A pass already waiting or running reads the server too; don't cut it short.
            if pass == nil, !Task.isCancelled { schedule(after: .zero) }
        }
    }

    /// A token couldn't be had: sign in again, or try again in a minute.
    private func record(_ error: AuthError) {
        if error == .signedOut {
            status = .needsSignIn
        } else {
            if error == .offline { trouble = max(trouble ?? .offline, .offline) }
            schedule(after: .seconds(error == .offline ? 15 : 60))
        }
    }

    private func record(_ outcome: SyncEngine.Outcome, waiting: SyncEngine.Waiting, stopped: Bool) {
        trouble = waiting.trouble
        chained = false
        switch outcome {
        case .needsSignIn:
            status = .needsSignIn
            Diagnostics.note("sync stopped for sign-in", area: "sync")
        case .sent(let sent, let remaining):
            status = remaining == 0 ? .upToDate : .pending(remaining)
            if remaining == 0 { syncedAt = .now }
            Diagnostics.note("sync finished", area: "sync", ["sent": .int(sent), "remaining": .int(remaining)])
            // A pass stopped on purpose, as for a delete, leaves the next one to whoever stopped it.
            guard !stopped else { return }
            if again {
                again = false
                schedule(after: .zero)
                chained = true
            } else if let next = waiting.nextAttempt {
                // Look again when the soonest change is due: a short wait after a blip, never more than a minute.
                let wait = min(60, max(1, next.timeIntervalSinceNow))
                schedule(after: .seconds(wait))
            }
        }
    }
}

/// Deleting on the server.
extension SyncService {
    /// Why deleting on the server didn't happen. Nothing on the phone changes.
    /// The delete calls return it rather than throw, so a screen shows it as is.
    public enum DeleteFailure: Error, Equatable, Sendable {
        /// No network or the server is down: try again in a moment.
        case offline
        /// The session ended: sign in again first.
        case needsSignIn
        /// The server refused.
        case failed
    }

    /// Deletes the account on the server: every row, every AI connection and
    /// the sign-in. Sync stops first so no pass sends anything back. With no
    /// account on this phone there is nothing to send. Nil when it went through.
    /// - Parameter appleCode: a fresh Sign in with Apple code, for a lifter who
    ///   signed in with Apple: the server ends Apple's grant with it first.
    ///   A refusal there never stops the delete.
    public func deleteAccount(appleCode: String? = nil) async -> DeleteFailure? {
        let failure = await deleteOnServer(area: "sync.delete-account") { api in
            if let appleCode {
                do {
                    try await api.revokeAppleSignIn(authorizationCode: appleCode)
                } catch {
                    Diagnostics.report(error, area: "sync.apple-revoke")
                }
            }
            try await api.deleteAccount()
        }
        if failure == nil { configuration = nil }
        return failure
    }

    /// Deletes every workout, program, draft, note, report and metric on the
    /// server; the account, settings, gyms and AI connections stay. Sync stops
    /// first so no pass sends a workout back. Nil when it went through.
    public func deleteAllData() async -> DeleteFailure? {
        await deleteOnServer(area: "sync.delete-data") { try await $0.deleteAllData() }
    }

    private func deleteOnServer(
        area: StaticString, _ call: (TopsetAPI) async throws -> Void
    ) async -> DeleteFailure? {
        guard let configuration else { return nil }
        await stopPass()
        do {
            try await call(try await configuration.api())
            Diagnostics.note("deleted on the server", area: area)
            return nil
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
            return .needsSignIn
        } catch AuthError.offline, APIError.unavailable(_), APIError.notHTTP {
            return .offline
        } catch {
            SyncEngine.log.error("Could not delete on the server: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "\(area)")
            return .failed
        }
    }
}
