import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("AI connections")
struct ConnectionsScreenTests {
    @Test("a connection reads its access and when it was last used")
    func detail() {
        let claude = AIConnection(client: .claude)
        #expect(ConnectionsScreen.detail(claude, now: .now) == "Read and propose · not used yet")
        claude.autoAcceptSessionTweaks = true
        #expect(ConnectionsScreen.detail(claude, now: .now).hasPrefix("Read, propose, small tweaks automatic · "))
    }
}
