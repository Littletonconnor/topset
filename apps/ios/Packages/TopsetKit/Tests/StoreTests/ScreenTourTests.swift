import APIClient
import Foundation
import Testing

@testable import Store

@Suite("The emptied phone a UI test starts from")
struct ScreenTourTests {
    @Test("the last lifter's account on the test server is signed out")
    func forgetsTheAccount() {
        let vault = TestVault()
        vault.save(
            AuthSession(
                accessToken: "at-1", refreshToken: "rt-1", expiresAt: .now.addingTimeInterval(3600),
                userID: "8d1b2f6a-3c4e-4f5a-9b7c-1d2e3f4a5b6c", email: "dana@example.com"))
        #expect(vault.load() != nil)
        ScreenTour.forgetAccount()
        #expect(vault.load() == nil)
    }
}
