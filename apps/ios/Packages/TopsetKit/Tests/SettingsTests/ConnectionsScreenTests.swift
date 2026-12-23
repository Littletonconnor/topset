import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("AI connections")
struct ConnectionsScreenTests {
    @Test("a connection reads when it was last used and whether it auto-accepts")
    func detail() {
        let claude = AIConnection(client: .claude)
        #expect(ConnectionsScreen.detail(claude, now: .now) == "Not used yet · auto-accept off")
        claude.autoAcceptSessionTweaks = true
        let now = Date.now
        claude.lastUsedAt = now
        let detail = ConnectionsScreen.detail(claude, now: now)
        #expect(detail.hasPrefix("Last used today "))
        #expect(detail.hasSuffix(" · auto-accept on"))
    }

    @Test("Connect another lists the apps not connected, and always Another app")
    func unconnected() {
        let clients = ConnectionsScreen.unconnected([AIConnection(client: .claude)])
        #expect(clients == [.chatgpt, .gemini, .cursor, .other])
        #expect(ConnectionsScreen.unconnected([]) == AIClient.allCases)
    }

    @Test("Can lists what the lifter allowed at sign-in, and reading always")
    func abilities() {
        #expect(ConnectionScreen.abilities([]).map(\.scope) == ["training:read"])
        #expect(
            ConnectionScreen.abilities(["training:read", "log:write", "health:read"]).map(\.scope)
                == ["training:read", "log:write"])
    }
}
