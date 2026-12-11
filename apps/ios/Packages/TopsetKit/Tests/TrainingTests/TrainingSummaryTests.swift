import Testing

@testable import Training

@Suite("Training summary")
struct TrainingSummaryTests {
    @Test("the block summary matches the hand-worked fixture end to end")
    func fixtureCases() throws {
        let doc = try rawFixture("summary")
        let catalog = ExerciseCatalog(indexing: try doc["exercises"].decode())
        let sessions: [SessionInput] = try doc["sessions"].decode()
        let planned: [PlannedSessionInput] = try doc["planned"].decode()
        let block: BlockInput = try doc["block"].decode()
        #expect(!doc["cases"].items.isEmpty)
        for c in doc["cases"].items {
            let input = TrainingSummary.Input(
                today: c["today"].text,
                period: try c["period"].decode(),
                compare: c["compare"] == .null ? nil : try c["compare"].decode(),
                sessions: sessions,
                catalog: catalog,
                planned: planned,
                block: block,
                metrics: nil,
                volumeBy: try c["volume_by"].decode(),
                series: c["series"] == .bool(true)
            )
            try expectMatch(TrainingSummary(input), c["expected"], c["name"].text)
        }
    }
}
