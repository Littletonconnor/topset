import Testing

@testable import Friends

@MainActor
@Suite("The trail's last look")
struct TrailScreenTests {
    @Test("who was behind counts only within the same week")
    func seen() {
        #expect(TrailScreen.behind("2026-12-21|a,b", monday: "2026-12-21") == ["a", "b"])
        #expect(TrailScreen.behind("2026-12-14|a,b", monday: "2026-12-21").isEmpty)
        #expect(TrailScreen.behind("2026-12-21|", monday: "2026-12-21").isEmpty)
        #expect(TrailScreen.behind("", monday: "2026-12-21").isEmpty)
    }
}
