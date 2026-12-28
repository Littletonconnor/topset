import Contracts
import Foundation
import Store
import Testing

@testable import Proposals

@Suite("A draft's phases")
struct DraftPhasesTests {
    private func day(_ name: String) -> ProgramDay {
        ProgramDay(
            dayKey: "", name: name, weekday: .mon,
            prescriptions: [
                Prescription(
                    slotKey: "", exerciseID: "back-squat", sets: 5, reps: WireRange(min: 3, max: 5), target: .rpe)
            ])
    }

    @Test("each starts the day after the one before it ends, with keys of its own")
    func dated() throws {
        let spec = ProgramSpec(
            name: "Winter Strength", goal: "strength", weeks: 4, startOn: "2027-01-04", days: [day("A")],
            phaseName: "More Reps",
            laterPhases: [
                PlanPhase(name: "Heavier", weeks: 4, days: [day("A"), day("B")]),
                PlanPhase(name: "Peak", weeks: 1, days: [day("A")]),
            ])
        let phases = DraftPhases.dated(spec)
        #expect(phases.map(\.name) == ["More Reps", "Heavier", "Peak"])
        #expect(phases.map { LocalDate.string(for: $0.start) } == ["2027-01-04", "2027-02-01", "2027-03-01"])
        #expect(phases[0].when.hasPrefix("4 weeks from "))
        #expect(phases[2].when.hasPrefix("1 week from "))
        #expect(phases[1].plan.days.map(\.dayKey) == ["a", "b"])
        #expect(DraftReview.daysAWeek(spec.phases) == "1–2")
        #expect(DraftReview.daysAWeek([]) == nil)
    }
}
