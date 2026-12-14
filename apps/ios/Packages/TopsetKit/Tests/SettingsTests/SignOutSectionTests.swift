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
            SignOutSection.message(for: check, photos: 0)
                == "Everything has reached your account. This iPhone's copy is removed.")
    }

    @Test("changes still waiting are counted, and the button says anyway")
    func unsent() {
        #expect(SignOutSection.button(for: .init(unsent: 3, hasAccount: true)) == "Sign out anyway")
        #expect(
            SignOutSection.message(for: .init(unsent: 3, hasAccount: true), photos: 0)
                == "3 changes haven't reached your account yet. Sync once you're online to keep them.")
        #expect(
            SignOutSection.message(for: .init(unsent: 1, hasAccount: true), photos: 0)
                == "1 change hasn't reached your account yet. Sync once you're online to keep it.")
    }

    @Test("a phone that never had an account points to Export")
    func noAccount() {
        let check = SyncService.SignOutCheck(unsent: 0, hasAccount: false)
        #expect(SignOutSection.button(for: check) == "Sign out anyway")
        #expect(SignOutSection.message(for: check, photos: 0).contains("Export"))
    }

    @Test("progress photos, which never sync, are named")
    func photos() {
        let message = SignOutSection.message(for: .init(unsent: 0, hasAccount: true), photos: 2)
        #expect(message.hasSuffix("Progress photos are kept on this iPhone only and are removed."))
    }
}
