import Testing

@testable import AppFeature

@Suite("DiagnosticsTrail")
struct DiagnosticsTrailTests {
    @Test("a sheet's trail name drops the id it was opened with")
    func names() {
        #expect(AppSheet.review("proposal-1234").trailName == "review")
        #expect(AppSheet.exercise("bench-press").trailName == "exercise")
        #expect(AppSheet.connectAI.trailName == "connectAI")
        #expect(AppSheet.wayBack("bench-press").trailName == "wayBack")
    }
}
