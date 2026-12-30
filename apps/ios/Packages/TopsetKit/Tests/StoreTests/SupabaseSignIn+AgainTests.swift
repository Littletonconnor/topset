import APIClient
import Foundation
import SwiftData
import Testing

@testable import Store

/// A lifter whose workouts are on the phone and whose session isn't: it ended, or the app came over from another iPhone.
@MainActor
@Suite("Signing in again")
struct SignInAgainTests {
    typealias Answer = SupabaseSignInTests.Answer

    let sync: SyncService
    let vault = SupabaseSignInTests.MemoryVault()
    var context: ModelContext { sync.container.mainContext }

    init() throws {
        sync = SyncService(
            container: try TopsetStore.makeContainer(inMemory: true),
            defaults: UserDefaults(suiteName: "again-\(UUID().uuidString)") ?? .standard)
    }

    func signIn(_ transport: any HTTPTransport) throws -> SupabaseSignIn {
        SupabaseSignIn(
            backend: try #require(SupabaseSignInTests.backend), sync: sync, vault: vault, transport: transport)
    }

    /// The lifter on the phone, signed in with an email.
    @discardableResult
    func lifter(id: String = "ath_4D3CQPMF2E9XD9PZ0X5RZMMPVC") throws -> Athlete {
        let athlete = Athlete(id: id)
        athlete.signInRaw = Athlete.SignIn.email.rawValue
        athlete.email = "dana@example.com"
        athlete.displayName = "Dana B"
        context.insert(athlete)
        try context.save()
        return athlete
    }

    @Test("a phone with the workouts and no session asks to sign in again, and says nothing is deleted without one")
    func noSession() async throws {
        try lifter()
        await (try signIn(Answer(body: "{}"))).restore(retryAfter: [])
        #expect(sync.needsSignIn && sync.status == .needsSignIn)
        sync.schedule()
        #expect(sync.status == .needsSignIn)
        #expect(await sync.deleteAccount() == .needsSignIn)
        #expect(await sync.checkBeforeSignOut() == .init(unsent: 0, hasAccount: true, needsSignIn: true))
    }

    @Test("a phone that never had an account is not asked to sign in again")
    func neverSignedIn() async throws {
        context.insert(Athlete(displayName: "Dana", email: nil, appleUserID: nil, signIn: .device))
        await (try signIn(Answer(body: "{}"))).restore(retryAfter: [])
        #expect(!sync.needsSignIn)
    }

    @Test("the same account signs in again and the phone's own copy stays")
    func again() async throws {
        let athlete = try lifter()
        sync.status = .needsSignIn
        let answer = Answer(
            body: SupabaseSignInTests.session,
            api: ["/v1/me": (200, SupabaseSignInTests.profile), "/v1/gyms": (200, SupabaseSignInTests.gyms)])
        try await (try signIn(answer)).verify(code: "418207", email: "dana@example.com")
        #expect(!sync.needsSignIn && sync.configuration != nil)
        #expect(athlete.displayName == "Dana B")
    }

    @Test("another account never gets this phone's training, and hears whose it is")
    func anotherAccount() async throws {
        try lifter(id: "ath_someoneElse")
        let signIn = try signIn(Answer(body: SupabaseSignInTests.session))
        await #expect(throws: SignInError.otherAccount(.email, email: "dana@example.com")) {
            try await signIn.verify(code: "418207", email: "riley@example.com")
        }
        #expect(vault.load() == nil && sync.configuration == nil && signIn.athleteID == nil)
    }

    @Test("Topset's server down doesn't stop the lifter whose training is here from signing in again")
    func serverDown() async throws {
        let athlete = try lifter()
        sync.status = .needsSignIn
        let answer = Answer(body: SupabaseSignInTests.session, api: ["/v1/me": (503, #"{"error":"unreachable"}"#)])
        try await (try signIn(answer)).verify(code: "418207", email: "dana@example.com")
        #expect(!sync.needsSignIn && sync.configuration != nil)
        #expect(vault.load() != nil)
        #expect(athlete.displayName == "Dana B")
    }

    @Test("a phone with no training on it can't sign in until the account can be read")
    func serverDownNewPhone() async throws {
        let answer = Answer(body: SupabaseSignInTests.session, api: ["/v1/me": (503, #"{"error":"unreachable"}"#)])
        let signIn = try signIn(answer)
        await #expect(throws: SignInError.offline) {
            try await signIn.verify(code: "418207", email: "dana@example.com")
        }
        #expect(vault.load() == nil && sync.configuration == nil)
    }
}
