import Testing

@testable import Training

@Suite("Body trend")
struct BodyTrendTests {
    @Test("averages, changes and weeks match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("body-trend")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let entries: [BodyEntry] = try testCase["entries"].decode()
            try expectMatch(BodyTrend.of(entries), testCase["expected"], testCase["name"].text)
        }
    }
}
