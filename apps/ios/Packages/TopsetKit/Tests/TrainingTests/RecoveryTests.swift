import Testing

@testable import Training

@Suite("Recovery")
struct RecoveryTests {
    @Test("a period's readiness days match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("recovery")
        #expect(!doc["cases"].items.isEmpty)
        for c in doc["cases"].items {
            var metrics: [MetricInput] = []
            for series in c["series"].items {
                let values: [Double] = try series["values"].decode()
                for (offset, value) in values.enumerated() {
                    let day = LocalDay.adding(offset, to: series["from_date"].text)
                    metrics.append(MetricInput(type: series["type"].text, value: value, localDate: day))
                }
            }
            let recovery = Recovery.over(metrics, from: c["from"].text, to: c["to"].text, asOf: c["as_of"].text)
            try expectMatch(recovery, c["expected"], c["name"].text)
        }
    }
}
