import Store
import Testing

@testable import Settings

@MainActor
@Suite("Sign out")
struct SignOutSectionTests {
    @Test("with everything synced, it says so and asks plainly")
    func allSent() {
        let check = SyncService.SignOutCheck(unsent: 0, hasAccount: true)
        #expect(SignOutSection.button(for: check) == "Sign out")
        #expect(
            SignOutSection.message(for: check)
                == "Everything has reached your account. This iPhone's copy is removed.")
    }

    @Test("changes still waiting are counted, and the button says anyway")
    func unsent() {
        #expect(SignOutSection.button(for: .init(unsent: 3, hasAccount: true)) == "Sign out anyway")
        #expect(
            SignOutSection.message(for: .init(unsent: 3, hasAccount: true))
                == "3 changes haven't reached your account yet. Sync once you're online to keep them.")
        #expect(
            SignOutSection.message(for: .init(unsent: 1, hasAccount: true))
                == "1 change hasn't reached your account yet. Sync once you're online to keep it.")
    }

    @Test("a session that ended asks to sign in first, never only for a connection")
    func sessionEnded() {
        let ended = SyncService.SignOutCheck(unsent: 2, hasAccount: true, needsSignIn: true)
        #expect(SignOutSection.button(for: ended) == "Sign out anyway")
        #expect(SignOutSection.message(for: ended).contains("Sign in again first"))
        let sent = SyncService.SignOutCheck(unsent: 0, hasAccount: true, needsSignIn: true)
        #expect(SignOutSection.button(for: sent) == "Sign out anyway")
        #expect(SignOutSection.message(for: sent).contains("Sign in again first"))
    }

    @Test("a phone that never had an account points to Export")
    func noAccount() {
        let check = SyncService.SignOutCheck(unsent: 0, hasAccount: false)
        #expect(SignOutSection.button(for: check) == "Sign out anyway")
        #expect(SignOutSection.message(for: check).contains("Export"))
    }

    @Test("the question comes again only when more would be lost than it said")
    func asksAgain() {
        let told = SyncService.SignOutCheck(unsent: 1, hasAccount: true)
        #expect(SignOutSection.asksAgain(.init(unsent: 2, hasAccount: true), told: told))
        #expect(!SignOutSection.asksAgain(.init(unsent: 1, hasAccount: true), told: told))
        #expect(!SignOutSection.asksAgain(.init(unsent: 0, hasAccount: true), told: nil))
    }
}
