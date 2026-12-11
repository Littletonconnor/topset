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
        for testCase in doc["expected"].items {
            let date = testCase["local_date"].text
            let found = exposures.first { $0.localDate == date }
            try expectMatch(found?.prs, testCase["prs"], date)
        }
        for testCase in doc["periods"].items {
            let prs = PersonalRecords.across(exposures.within(testCase["from"].text, testCase["to"].text).map(\.prs))
            try expectMatch(prs, testCase["prs"], testCase["name"].text)
        }
    }
}
