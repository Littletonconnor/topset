import Testing

@testable import Training

@Suite("Readiness")
struct ReadinessTests {
    @Test("readiness-v1 matches the reference implementation")
    func fixtureCases() throws {
        let doc = try rawFixture("readiness")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let date = testCase["date"].text
            var metrics: [MetricInput] = []
            for series in testCase["series"].items {
                let values: [Double] = try series["values"].decode()
                for (offset, value) in values.enumerated() {
                    let day = LocalDay.adding(offset, to: series["from_date"].text)
                    metrics.append(MetricInput(type: series["type"].text, value: value, localDate: day))
                }
            }
            if case .object(let today) = testCase["today"] {
                for (type, samples) in today {
                    let values: [Double] = try samples.decode()
                    metrics += values.map { MetricInput(type: type, value: $0, localDate: date) }
                }
            }
            try expectMatch(Readiness.score(metrics, on: date), testCase["expected"], testCase["name"].text)
        }
    }
}
