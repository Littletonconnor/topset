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

    public private(set) var status: Status = .waitingForAccount
    /// When the last pass left nothing waiting, for "Synced just now".
    public private(set) var syncedAt: Date?
    public var configuration: SyncConfiguration? {
        didSet { schedule() }
    }

    private let engine: SyncEngine
    private var pass: Task<Void, Never>?
    /// Counts passes, so a finished one clears `pass` only if no newer one replaced it.
    private var passes = 0

    public init(container: ModelContainer, configuration: SyncConfiguration? = nil) {
        engine = SyncEngine(modelContainer: container)
        self.configuration = configuration
    }

    /// Asks for a sync pass soon. Calls in quick succession share one pass, so
    /// a burst of logged sets becomes one request.
    public func schedule(after delay: Duration = .seconds(2)) {
        guard let configuration else {
            status = .waitingForAccount
            return
        }
        pass?.cancel()
        passes += 1
        let number = passes
        pass = Task { [engine] in
            defer { if self.passes == number { self.pass = nil } }
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            let api: TopsetAPI
            do throws(AuthError) {
                api = try await configuration.api()
            } catch {
                self.record(error)
                return
            }
            let outcome = await engine.drain(using: api, athleteID: configuration.athleteID)
            self.record(outcome)
        }
    }

    /// Runs a sync pass now and then every `interval` for as long as the
    /// calling task runs, so a draft an AI sends while the app is open shows
    /// up without a relaunch. Run it from a `.task` tied to the app being
    /// active, which ends it when the app goes to the background.
    public func keepFresh(every interval: Duration = .seconds(60)) async {
        schedule(after: .zero)
        while !Task.isCancelled {
            try? await Task.sleep(for: interval)
            // A pass already waiting or running reads the server too; don't cut it short.
            if pass == nil, !Task.isCancelled { schedule(after: .zero) }
        }
    }

    /// Reads the lifter's AI connections every few seconds for as long as the
    /// calling task runs, so Connect your AI moves on soon after the lifter
    /// approves the sign-in in their AI app. Run it from a screen's `.task`,
    /// which ends it when the screen goes.
    public func watchConnections(every interval: Duration = .seconds(3)) async {
        while !Task.isCancelled {
            if let configuration {
                do {
                    try await engine.pullConnections(using: try await configuration.api())
                } catch AuthError.signedOut, APIError.unauthorized {
                    status = .needsSignIn
                    return
                } catch {
                    SyncEngine.log.error("Could not read connections: \(String(describing: error), privacy: .public)")
                    Diagnostics.report(error, area: "sync.read-connections")
                }
            }
            try? await Task.sleep(for: interval)
        }
    }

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
    public func deleteAccount() async -> DeleteFailure? {
        let failure = await deleteOnServer(area: "sync.delete-account") { try await $0.deleteAccount() }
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
        pass?.cancel()
        await pass?.value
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

    /// A token couldn't be had: sign in again, or try again in a minute.
    private func record(_ error: AuthError) {
        if error == .signedOut {
            status = .needsSignIn
        } else {
            schedule(after: .seconds(60))
        }
    }

    private func record(_ outcome: SyncEngine.Outcome) {
        switch outcome {
        case .needsSignIn:
            status = .needsSignIn
            Diagnostics.note("sync stopped for sign-in", area: "sync")
        case .sent(let sent, let remaining):
            status = remaining == 0 ? .upToDate : .pending(remaining)
            if remaining == 0 { syncedAt = .now }
            Diagnostics.note("sync finished", area: "sync", ["sent": .int(sent), "remaining": .int(remaining)])
            // Entries that failed wait for their backoff; look again then.
            if remaining > 0 { schedule(after: .seconds(60)) }
        }
    }
}
