import Testing

@testable import Training

@Suite("e1RM trend")
struct TrendTests {
    @Test("slopes, labels and words match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("trend")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let points: [WeekPoint] = try testCase["points"].decode()
            let exposures: Int = try testCase["exposures"].decode()
            try expectMatch(Trend.of(points, exposures: exposures), testCase["expected"], testCase["name"].text)
        }
    }
}
