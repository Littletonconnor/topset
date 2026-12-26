import Testing

@testable import History

@Suite("What one of something is called")
struct SessionNounTests {
    @Test("runs, rides, classes, swims and sessions")
    func nouns() {
        #expect(SessionNoun.of("outdoor-run") == .run)
        #expect(SessionNoun.of("walk") == .walk)
        #expect(SessionNoun.of("stationary-bike") == .ride)
        #expect(SessionNoun.of("spin-bike") == .class)
        #expect(SessionNoun.of("swimming") == .swim)
        #expect(SessionNoun.of("rowing-machine") == .session)
        #expect(SessionNoun.class.count(1) == "1 class")
        #expect(SessionNoun.class.all(14) == "All 14 classes")
        #expect(SessionNoun.workout.all(1) == "1 workout")
    }
}
