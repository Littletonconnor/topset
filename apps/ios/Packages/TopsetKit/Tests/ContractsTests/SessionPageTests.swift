import Foundation
import Testing

@testable import Contracts

@Suite("Session page")
struct SessionPageTests {
    func page(earlier: String) throws -> Data {
        let session = String(decoding: try SessionRecordTests.schemaFixture(), as: UTF8.self)
        return Data(#"{"sessions":[\#(session),{"id":"ses_odd"}],"earlier":\#(earlier)}"#.utf8)
    }

    @Test("reads the window's workouts and where the next page ends, counting one it can't read")
    func readsPage() throws {
        let page = try WireFormat.decoder().decode(SessionPage.self, from: page(earlier: #""2026-11-30""#))
        #expect(page.sessions.map(\.name) == ["Push A"])
        #expect(page.unreadable == 1)
        #expect(page.earlier == "2026-11-30")
    }

    @Test("no earlier workout reads as the first page reached")
    func firstWorkout() throws {
        let page = try WireFormat.decoder().decode(SessionPage.self, from: page(earlier: "null"))
        #expect(page.earlier == nil)
    }
}
