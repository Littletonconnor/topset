import Testing

@testable import Training

@Suite("Lift flags")
struct LiftFlagsTests {
    @Test("stall and RPE drift match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("flags")
        let exercise: ExerciseInput = try doc["exercise"].decode()
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let sessions: [SessionInput] = try testCase["sessions"].decode()
            let exposures = LiftHistory(sessions, catalog: ExerciseCatalog(indexing: [exercise]))[exercise.id]
            try expectMatch(
                LiftFlags(exposures, asOf: testCase["as_of"].text), testCase["expected"], testCase["name"].text)
        }
    }
}
