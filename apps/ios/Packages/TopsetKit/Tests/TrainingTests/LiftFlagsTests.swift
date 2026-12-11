import Testing

@testable import Training

@Suite("Lift flags")
struct LiftFlagsTests {
    @Test("stall and RPE drift match the fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("flags")
        let exercise: ExerciseInput = try doc["exercise"].decode()
        #expect(!doc["cases"].items.isEmpty)
        for c in doc["cases"].items {
            let sessions: [SessionInput] = try c["sessions"].decode()
            let exposures = LiftHistory(sessions, catalog: ExerciseCatalog(indexing: [exercise]))[exercise.id]
            try expectMatch(LiftFlags(exposures, asOf: c["as_of"].text), c["expected"], c["name"].text)
        }
    }
}
