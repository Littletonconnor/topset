import Testing

@testable import Training

@Suite("Body pace")
struct BodyPaceTests {
    @Test("targets match the fixture")
    func targets() throws {
        let doc = try rawFixture("body-pace")
        #expect(!doc["targets"].items.isEmpty)
        for testCase in doc["targets"].items {
            let expected = testCase["expected"]
            let aim: Double = try expected["aim_lb_week"].decode()
            let low: Double = try expected["low_lb_week"].decode()
            let high: Double = try expected["high_lb_week"].decode()
            let target = try target(testCase)
            #expect(abs(target.aim - aim) < 1e-9)
            #expect(abs(target.low - low) < 1e-9)
            #expect(abs(target.high - high) < 1e-9)
        }
    }

    @Test("paces, verdicts and calories match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("body-pace")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let entries: [BodyEntry] = try testCase["entries"].decode()
            let since: String = try testCase["since"].decode()
            let pace = BodyPace.of(entries.reversed(), since: since, target: try target(testCase))
            try expectMatch(pace, testCase["expected"], testCase["name"].text)
        }
    }

    private func target(_ testCase: JSONValue) throws -> BodyTarget {
        let direction: BodyDirection = try testCase["direction"].decode()
        let weight: Double = try testCase["weight_lb"].decode()
        let advanced: Bool = try testCase["advanced"].decode()
        return BodyTarget(direction, weightLb: weight, advanced: advanced)
    }
}
