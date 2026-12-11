import Testing

@testable import Training

@Suite("Weekly volume")
struct VolumeTests {
    @Test("weekly volume matches the hand-worked weeks")
    func fixtureWeeks() throws {
        let doc = try rawFixture("volume")
        let exercises: [ExerciseInput] = try doc["exercises"].decode()
        let sessions: [SessionInput] = try doc["sessions"].decode()
        let weeks = Volume.weekly(sessions, catalog: ExerciseCatalog(indexing: exercises))
        try expectMatch(weeks, doc["expected"], "volume")
    }
}
