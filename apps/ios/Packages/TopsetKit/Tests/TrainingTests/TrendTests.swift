import Testing

@testable import Training

@Suite("e1RM trend")
struct TrendTests {
    @Test("slopes, labels and words match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("trend")
        #expect(!doc["cases"].items.isEmpty)
        for c in doc["cases"].items {
            let points: [WeekPoint] = try c["points"].decode()
            let exposures: Int = try c["exposures"].decode()
            try expectMatch(Trend.of(points, exposures: exposures), c["expected"], c["name"].text)
        }
    }
}
