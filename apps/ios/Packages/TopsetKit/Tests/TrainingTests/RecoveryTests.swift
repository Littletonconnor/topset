import Testing

@testable import Training

@Suite("Recovery")
struct RecoveryTests {
    @Test("a period's readiness days match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("recovery")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            var metrics: [MetricInput] = []
            for series in testCase["series"].items {
                let values: [Double] = try series["values"].decode()
                for (offset, value) in values.enumerated() {
                    let day = LocalDay.adding(offset, to: series["from_date"].text)
                    metrics.append(MetricInput(type: series["type"].text, value: value, localDate: day))
                }
            }
            let recovery = Recovery.over(
                metrics, from: testCase["from"].text, to: testCase["to"].text, asOf: testCase["as_of"].text)
            try expectMatch(recovery, testCase["expected"], testCase["name"].text)
        }
    }
}
