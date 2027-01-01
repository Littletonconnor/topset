import Contracts
import Foundation
import Observation
import Store

/// Asks for a code. When sign-in first wants to know that a person is asking, it has `PersonCheck` open the
/// check's page and sends again with the answer. Most people see nothing but a slightly longer wait.
@MainActor
@Observable
final class CodeSender {
    /// The page to run, while a check is under way.
    private(set) var page: URL?
    /// The check is waiting for the person to tap it.
    private(set) var isAsking = false
    /// A code is being asked for, so a second tap waits for it.
    private(set) var isSending = false

    private let signIn: any SignInService
    private let limit: Duration
    /// The check is for a passkey nobody asked for, so it is never worth a tap.
    private var isQuiet = false
    private var waiting: CheckedContinuation<Result<String, SignInError>, Never>?
    private var clock: Task<Void, Never>?

    /// - Parameter limit: how long a check that asks for nothing may take.
    init(signIn: any SignInService, limit: Duration = .seconds(15)) {
        self.signIn = signIn
        self.limit = limit
    }

    func send(to email: String) async throws(SignInError) {
        isSending = true
        defer { isSending = false }
        do throws(SignInError) {
            try await signIn.sendCode(to: email, proof: nil)
        } catch .needsCheck {
            guard let checkPage = signIn.checkPage else { throw .needsCheck }
            let proof = try await run(checkPage).get()
            try await signIn.sendCode(to: email, proof: proof)
        }
    }

    /// What a passkey signs, asked for while the person looks at the email field. Nil when there is no passkey to
    /// offer, the check wants a tap, or a code was asked for first.
    func passkeyChallenge() async -> PasskeyChallenge? {
        var offer = await signIn.passkeyChallenge(proof: nil)
        if offer == .needsCheck, waiting == nil, !Task.isCancelled, let checkPage = signIn.checkPage {
            guard case .success(let proof) = await run(checkPage, quietly: true), !Task.isCancelled else { return nil }
            offer = await signIn.passkeyChallenge(proof: proof)
        }
        guard case .challenge(let challenge) = offer else { return nil }
        return challenge
    }

    /// Takes what the page reports. Nothing is listened to once the check is over.
    func take(_ report: PersonCheckReport) {
        guard waiting != nil else { return }
        switch report {
        case .asking where isQuiet: cancel()
        case .asking:
            clock?.cancel()
            isAsking = true
        case .passed(let proof): finish(.success(proof))
        case .failed(let error): finish(.failure(error))
        }
    }

    /// Stops a check, as leaving the screen does.
    func cancel() {
        finish(.failure(.needsCheck))
    }

    private func run(_ checkPage: URL, quietly: Bool = false) async -> Result<String, SignInError> {
        cancel()
        isQuiet = quietly
        return await withCheckedContinuation { continuation in
            waiting = continuation
            page = checkPage
            clock = Task { [limit] in
                try? await Task.sleep(for: limit)
                guard !Task.isCancelled else { return }
                finish(.failure(.needsCheck))
            }
        }
    }

    private func finish(_ result: Result<String, SignInError>) {
        clock?.cancel()
        clock = nil
        page = nil
        isAsking = false
        waiting?.resume(returning: result)
        waiting = nil
    }
}
