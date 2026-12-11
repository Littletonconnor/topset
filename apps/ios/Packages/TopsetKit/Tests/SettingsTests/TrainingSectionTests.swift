import Testing

@testable import Settings

@MainActor
@Suite("Rest times")
struct TrainingSectionTests {
    @Test("rest reads as minutes and seconds", arguments: [(90, "1:30"), (150, "2:30"), (45, "0:45"), (600, "10:00")])
    func text(seconds: Int, expected: String) {
        #expect(RestTimes.text(seconds) == expected)
    }
}
