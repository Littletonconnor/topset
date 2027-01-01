import Contracts
import Foundation
import Store
import Testing

@testable import Onboarding

@MainActor
@Suite("Code check")
struct CodeCheckTests {
    /// Takes a while to answer, like the network, and counts the checks.
    final class SlowSignIn: SignInService {
        let sendsEmail = true
        let athleteID: AthleteID? = nil
        var verified = 0
        var answer: SignInError?

        let checkPage: URL? = nil

        func sendCode(to email: String, proof: String?) async throws(SignInError) {}

        func verify(code: String, email: String) async throws(SignInError) {
            verified += 1
            try? await Task.sleep(for: .milliseconds(50))
            if let answer { throw answer }
        }

        func signInWithApple(identityToken: Data?, nonce: String?) async throws(SignInError) {}

        func readSwitches() async {}

        func signOut() {}
    }

    @Test("the same code reported twice is checked once and moves on once")
    func duplicate() async {
        let signIn = SlowSignIn()
        var moves = 0
        let check = CodeCheck(email: "dana@example.com", signIn: signIn, pause: .zero) { moves += 1 }
        check.type("418207")
        check.type("418207")
        await check.pending?.value
        #expect(signIn.verified == 1)
        #expect(moves == 1)
        #expect(check.phase == .verified)
    }

    @Test("a wrong code shows why and lets the lifter type again")
    func wrong() async {
        let signIn = SlowSignIn()
        signIn.answer = .wrongCode
        let check = CodeCheck(email: "dana@example.com", signIn: signIn, pause: .zero) {}
        check.type("000000")
        await check.pending?.value
        #expect(check.phase == .failed(.wrongCode))
        #expect(check.shakes == 1)
        check.type("41820")
        #expect(check.phase == .typing)
    }

    @Test("leaving mid-check never leaves the spinner up")
    func cancelled() async {
        let signIn = SlowSignIn()
        var moves = 0
        let check = CodeCheck(email: "dana@example.com", signIn: signIn, pause: .zero) { moves += 1 }
        check.type("418207")
        let running = check.pending
        check.cancel()
        await running?.value
        #expect(check.phase == .typing)
        #expect(moves == 0)
    }
}
