import Store
import Testing

@MainActor
@Suite("On-device sign-in")
struct OnDeviceSignInTests {
    @Test("it says it sends no email")
    func sendsNoEmail() {
        #expect(!OnDeviceSignIn().sendsEmail)
    }

    @Test("any six or eight digits pass", arguments: ["418207", "41820799"])
    func digits(code: String) async throws {
        try await OnDeviceSignIn().verify(code: code, email: "dana@example.com")
    }

    @Test("anything else is a wrong code", arguments: ["", "41820", "4182070", "41820a", "４１８２０７"])
    func wrongCode(code: String) async {
        await #expect(throws: SignInError.wrongCode) {
            try await OnDeviceSignIn().verify(code: code, email: "dana@example.com")
        }
    }
}
