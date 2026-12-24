import Testing

@testable import Training

@Suite("Kinds of cardio")
struct CardioActivityTests {
    @Test("every kind is cardio in the catalog's list, with a name of its own")
    func known() {
        #expect(CardioActivity.allCases.count == 18)
        #expect(CardioActivity.allCases.allSatisfy { CardioExercises.isCardio($0.exerciseID) })
        #expect(Set(CardioActivity.allCases.map(\.title)).count == 18)
        #expect(
            CardioActivity.allCases.filter(\.isOnFoot).allSatisfy { CardioExercises.isOnFoot($0.exerciseID) })
    }

    @Test(
        "search knows brands, other names and the start of a word",
        arguments: [
            ("peloton", [CardioActivity.spinClass]), ("Stairmaster", [.stairClimber]), ("zumba", [.danceClass]),
            ("swi", [.poolSwim]), ("treadmill w", [.treadmillWalk]), ("orangetheory", [.hiitClass]), ("squat", []),
        ])
    func search(typed: String, found: [CardioActivity]) {
        #expect(CardioActivity.matching(typed) == found)
    }

    @Test("an empty search shows every kind")
    func emptySearch() {
        #expect(CardioActivity.matching("  ") == CardioActivity.allCases)
        #expect(CardioActivity.matching("bike").contains(.spinClass))
    }

    @Test("each kind says what it tracks")
    func lines() {
        #expect(CardioActivity.outdoorRide.line == "Distance from GPS")
        #expect(CardioActivity.treadmillRun.line == "Distance from steps")
        #expect(CardioActivity.spinClass.line == "Time and heart rate")
        #expect(CardioActivity.poolSwim.line == "Time")
    }

    @Test("a class goes on with the app closed; a run needs its steps")
    func keptGoing() {
        #expect(CardioActivity.spinClass.keptGoing(away: 2700, steps: nil))
        #expect(!CardioActivity.spinClass.keptGoing(away: 4 * 3600, steps: 0))
        #expect(!CardioActivity.outdoorRun.keptGoing(away: 2700, steps: 10))
        #expect(CardioActivity.outdoorRun.keptGoing(away: 2700, steps: 7000))
    }
}
