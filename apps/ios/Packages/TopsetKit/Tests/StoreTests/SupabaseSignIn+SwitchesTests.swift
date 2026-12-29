import APIClient
import Foundation
import SwiftData
import Synchronization
import Testing

@testable import Store

/// What is turned on is read beside signing in, and on its own for a lifter with no account.
@MainActor
@Suite("Supabase sign-in, switches")
struct SupabaseSignInSwitchesTests {
    typealias Answer = SupabaseSignInTests.Answer

    let sync: SyncService

    init() throws {
        sync = SyncService(
            container: try TopsetStore.makeContainer(inMemory: true),
            defaults: UserDefaults(suiteName: "switches-\(UUID().uuidString)") ?? .standard)
    }

    func signIn(_ transport: any HTTPTransport) throws -> SupabaseSignIn {
        let backend = try #require(SupabaseSignInTests.backend)
        return SupabaseSignIn(
            backend: backend, sync: sync, vault: SupabaseSignInTests.MemoryVault(), transport: transport)
    }

    @Test("signing in asks whether payment is on, so the page comes before Today")
    func switches() async throws {
        let transport = Answer(
            body: SupabaseSignInTests.session, api: ["/v1/features": (200, #"{"features":[],"oldest_build":0}"#)])
        try await signIn(transport).verify(code: "418207", email: "dana@example.com")
        #expect(transport.sent.withLock { $0 }.contains("/v1/features"))
    }

    @Test("with no account it asks what is on for everyone, naming nobody")
    func withoutAccount() async throws {
        let transport = Answer(body: #"{"features":[],"oldest_build":0}"#)
        let signIn = try signIn(transport)
        await signIn.readSwitches()
        #expect(transport.sent.withLock { $0 } == ["/features"])
        #expect(sync.configuration == nil)
    }
}
