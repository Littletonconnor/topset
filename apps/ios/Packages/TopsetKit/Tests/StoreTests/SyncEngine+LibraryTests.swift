import Contracts
import Testing

@testable import Store

struct SyncEngineLibraryTests {
    @Test func namesTheAIBehindARestoredVersion() {
        let claude = Actor(kind: .ai, connectionId: "con_01JBY4C8T2D6G0H3K5M7N9P1QR", name: "Claude")
        #expect(SyncEngine.authorName(claude, fallback: "AI") == "Claude")
        #expect(SyncEngine.authorName(Actor(kind: .import, name: "Strong import"), fallback: "You") == "Strong import")
    }

    @Test func keepsTheFallbackForTheLifterOrWhenTheServerDoesNotSay() {
        #expect(SyncEngine.authorName(.you, fallback: "AI") == "AI")
        #expect(SyncEngine.authorName(nil, fallback: "You") == "You")
    }
}
