import Testing

@testable import Training

@Suite("Personal records")
struct PersonalRecordsTests {
    @Test("each session's PRs and each period's PRs match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("prs")
        let exercise: ExerciseInput = try doc["exercise"].decode()
        let sessions: [SessionInput] = try doc["sessions"].decode()
        let exposures = LiftHistory(sessions, catalog: ExerciseCatalog(indexing: [exercise]))[exercise.id]
        #expect(!doc["expected"].items.isEmpty)
        for c in doc["expected"].items {
            let date = c["local_date"].text
            let found = exposures.first { $0.localDate == date }
            try expectMatch(found?.prs, c["prs"], date)
        }
        for c in doc["periods"].items {
            let prs = PersonalRecords.across(exposures.within(c["from"].text, c["to"].text).map(\.prs))
            try expectMatch(prs, c["prs"], c["name"].text)
        }
    }
}
