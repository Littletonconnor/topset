import Foundation
import Testing

@testable import Onboarding

@MainActor
@Suite("Sign-in identity")
struct SignInIdentityTests {
    @Test("Apple's name parts become one display name")
    func name() {
        var parts = PersonNameComponents()
        parts.givenName = "Dana"
        parts.familyName = "Reyes"
        #expect(SignInIdentity.name(from: parts) == "Dana Reyes")
        #expect(SignInIdentity.name(from: nil).isEmpty)
    }

    @Test(
        "only plausible addresses count as email",
        arguments: [
            ("dana@example.com", true),
            (" dana@example.com ", true),
            ("dana@example", false),
            ("@example.com", false),
            ("dana example@x.com", false),
            ("dana@.com", false),
        ])
    func email(text: String, valid: Bool) {
        #expect(SignInIdentity.isEmail(text) == valid)
    }
}
