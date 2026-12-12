import Contracts
import Testing

@testable import Home

@Suite("Week tally")
struct WeekTallyTests {
    @Test("plans count the program's days and their sets")
    func planned() {
        let plan = ProgramSpec(
            name: "Starter", goal: "strength", weeks: 8,
            days: [
                HomeFixtures.day("squat", .mon, sets: [4, 3]),
                HomeFixtures.day("bench", .tue, sets: [4]),
            ])
        let tally = WeekTally(workouts: 1, sets: 7, program: plan)
        #expect(tally.plannedWorkouts == 2)
        #expect(tally.plannedSets == 11)
    }

    @Test("without a program there is nothing to count against")
    func noPlan() {
        let tally = WeekTally(workouts: 2, sets: 30, program: nil)
        #expect(tally.plannedWorkouts == nil)
        #expect(tally.plannedSets == nil)
    }
}
