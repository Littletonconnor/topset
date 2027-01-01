import APIClient
import Contracts
import Foundation
import Observation

/// The account's passkey on You › Account: whether there is one, adding it and taking it off. It lives on the
/// account, so it is read from there each time the page opens, and nothing shows until the answer is in.
@MainActor
@Observable
public final class PasskeyBook {
    public enum State: Equatable {
        /// Not read yet, or it couldn't be.
        case unknown
        case none
        case added(Passkey)
    }

    public private(set) var state = State.unknown
    public private(set) var isBusy = false
    /// Why the last tap didn't go through.
    public private(set) var problem: SignInError?

    private let account: AccountSession?
    private let sheet: any PasskeySheet

    /// - Parameter account: the signed-in account; nil in previews and before sign-in.
    public init(account: AccountSession?, sheet: any PasskeySheet = SystemPasskeySheet()) {
        self.account = account
        self.sheet = sheet
    }

    public func load() async {
        guard let account, !isBusy else { return }
        do throws(AuthError) {
            let found = try await account.passkeys()
            state = found.first.map(State.added) ?? .none
        } catch {
            // The page is complete without it: the next visit asks again.
            if error == .failed { Diagnostics.report(error, area: "auth.passkey-list") }
        }
    }

    public func add() async {
        await work { (account) async throws(SignInError) in
            let challenge = try await Self.calling { () async throws(AuthError) in
                try await account.newPasskeyChallenge()
            }
            guard let made = try await sheet.make(for: challenge) else { return }
            let kept = try await Self.calling { () async throws(AuthError) in
                try await account.add(made, for: challenge)
            }
            state = .added(kept)
            Diagnostics.note("passkey added", area: "auth")
        }
    }

    public func remove() async {
        guard case .added(let passkey) = state else { return }
        await work { (account) async throws(SignInError) in
            try await Self.calling { () async throws(AuthError) in try await account.removePasskey(id: passkey.id) }
            state = .none
            Diagnostics.note("passkey removed", area: "auth")
        }
    }

    private func work(_ body: (AccountSession) async throws(SignInError) -> Void) async {
        guard let account, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        problem = nil
        do throws(SignInError) {
            try await body(account)
        } catch {
            problem = error
        }
    }

    private static func calling<Answer: Sendable>(
        _ call: () async throws(AuthError) -> Answer
    ) async throws(SignInError) -> Answer {
        do throws(AuthError) {
            return try await call()
        } catch {
            Diagnostics.report(error, area: "auth.passkey")
            throw SignInError(error)
        }
    }
}
