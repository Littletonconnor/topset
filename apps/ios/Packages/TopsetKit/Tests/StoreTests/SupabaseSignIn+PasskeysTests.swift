import APIClient
import Contracts
import Foundation
import Synchronization
import Testing

@testable import Store

@MainActor
@Suite("Signing in with a passkey")
struct SupabaseSignInPasskeysTests {
    final class Sheet: PasskeySheet {
        var signed: SignedPasskey?
        var forgotten: [Data] = []
        init(signed: SignedPasskey?) { self.signed = signed }
        func make(for challenge: PasskeyChallenge) async throws(SignInError) -> NewPasskey? { nil }
        func sign(_ challenge: PasskeyChallenge) async throws(SignInError) -> SignedPasskey? { signed }
        func forget(_ credentialID: Data, domain: String) async { forgotten.append(credentialID) }
    }

    static let challenge = PasskeyChallenge(id: "c", challenge: Data([1]), domain: "gettopset.app")
    static let signed = SignedPasskey(
        credentialID: Data([7]), clientData: Data(), authenticatorData: Data(), signature: Data(), userID: Data())

    private func service(
        _ sheet: Sheet, _ answer: SupabaseSignInTests.Answer
    ) throws -> SupabaseSignIn {
        SupabaseSignIn(
            backend: try #require(SupabaseSignInTests.backend), sync: try SupabaseSignInTests().sync,
            vault: SupabaseSignInTests.MemoryVault(), transport: answer, passkeySheet: sheet)
    }

    @Test("the chosen passkey opens its account")
    func signsIn() async throws {
        let signIn = try service(Sheet(signed: Self.signed), .init(body: SupabaseSignInTests.session))
        #expect(try await signIn.signIn(signing: Self.challenge) == PasskeyAccount(email: "dana@example.com"))
        #expect(signIn.athleteID?.rawValue == "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC")
    }

    @Test("with none on this phone nobody is signed in and nothing is sent")
    func none() async throws {
        let answer = SupabaseSignInTests.Answer(body: SupabaseSignInTests.session)
        let signIn = try service(Sheet(signed: nil), answer)
        #expect(try await signIn.signIn(signing: Self.challenge) == nil)
        #expect(signIn.athleteID == nil)
        #expect(answer.sent.withLock { $0.isEmpty })
    }

    @Test("a passkey no account has is said so and stops being offered")
    func unknown() async throws {
        let sheet = Sheet(signed: Self.signed)
        let signIn = try service(
            sheet, .init(status: 400, body: #"{"error_code":"webauthn_credential_not_found"}"#))
        await #expect(throws: SignInError.unknownPasskey) { try await signIn.signIn(signing: Self.challenge) }
        #expect(sheet.forgotten == [Data([7])])
    }

    @Test("no challenge is asked for while passkeys are off")
    func off() async throws {
        let answer = SupabaseSignInTests.Answer(body: "{}")
        #expect(try await service(Sheet(signed: nil), answer).passkeyChallenge(proof: nil) == .none)
        #expect(answer.sent.withLock { $0.isEmpty })
    }
}
