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
        for testCase in doc["cases"].items {
            let input = TrainingSummary.Input(
                today: testCase["today"].text,
                period: try testCase["period"].decode(),
                compare: testCase["compare"] == .null ? nil : try testCase["compare"].decode(),
                sessions: sessions,
                catalog: catalog,
                planned: planned,
                block: block,
                metrics: nil,
                volumeBy: try testCase["volume_by"].decode(),
                series: testCase["series"] == .bool(true)
            )
            try expectMatch(TrainingSummary(input), testCase["expected"], testCase["name"].text)
        }
    }
}
