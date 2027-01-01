import Contracts
import Foundation
import Store
import Testing

@testable import Onboarding

@MainActor
@Suite("Code sender")
struct CodeSenderTests {
    /// Wants a check before it emails, unless `isOpen`, and keeps the proofs it was sent.
    final class GuardedSignIn: SignInService {
        let sendsEmail = true
        let athleteID: AthleteID? = nil
        let checkPage = URL(string: "https://topset.test/sign-in/check")
        var isOpen = false
        var proofs: [String?] = []

        func sendCode(to email: String, proof: String?) async throws(SignInError) {
            proofs.append(proof)
            if proof == nil, !isOpen { throw .needsCheck }
        }

        func verify(code: String, email: String) async throws(SignInError) {}

        func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError) {}

        func readSwitches() async {}

        func signOut() {}
    }

    /// Starts a send and waits until the check's page is wanted.
    private func started(_ sender: CodeSender) async -> Task<SignInError?, Never> {
        let sending = Task { () -> SignInError? in
            do throws(SignInError) {
                try await sender.send(to: "dana@example.com")
                return nil
            } catch {
                return error
            }
        }
        while sender.page == nil { await Task.yield() }
        return sending
    }

    @Test("no check runs when sign-in doesn't ask for one")
    func open() async throws {
        let signIn = GuardedSignIn()
        signIn.isOpen = true
        let sender = CodeSender(signIn: signIn)
        try await sender.send(to: "dana@example.com")
        #expect(signIn.proofs == [nil])
        #expect(sender.page == nil)
    }

    @Test("the check's answer goes with the second ask, and its page closes")
    func passed() async {
        let signIn = GuardedSignIn()
        let sender = CodeSender(signIn: signIn)
        let sending = await started(sender)
        #expect(sender.page == signIn.checkPage)
        sender.take(.asking)
        #expect(sender.isAsking)
        sender.take(.passed("token"))
        #expect(await sending.value == nil)
        #expect(signIn.proofs == [nil, "token"])
        #expect(sender.page == nil)
        #expect(!sender.isAsking)
    }

    @Test("a check that fails, is left or never answers says so and emails nothing")
    func unfinished() async {
        let signIn = GuardedSignIn()
        let failing = CodeSender(signIn: signIn)
        var sending = await started(failing)
        failing.take(.failed(.offline))
        #expect(await sending.value == .offline)

        let left = CodeSender(signIn: signIn)
        sending = await started(left)
        left.cancel()
        #expect(await sending.value == .needsCheck)

        let silent = CodeSender(signIn: signIn, limit: .milliseconds(20))
        sending = await started(silent)
        #expect(await sending.value == .needsCheck)
        #expect(signIn.proofs == [nil, nil, nil])
    }

    @Test("only the page's own messages are understood")
    func messages() {
        #expect(CodeSender.Report(["state": "asking"]) == .asking)
        #expect(CodeSender.Report(["state": "passed", "token": "abc"]) == .passed("abc"))
        #expect(CodeSender.Report(["state": "failed"]) == .failed(.needsCheck))
        #expect(CodeSender.Report(["state": "passed"]) == nil)
        #expect(CodeSender.Report([:]) == nil)
    }
}
