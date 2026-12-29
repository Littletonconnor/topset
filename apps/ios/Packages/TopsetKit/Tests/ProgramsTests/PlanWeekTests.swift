import Contracts
import Testing
import Training

@testable import Programs

@Suite("Plan week")
struct PlanWeekTests {
    private let squat = Prescription(
        slotKey: "squat.1", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 4, max: 6), target: .load(lb: 250))

    private func plan(deload: PlanDeload?) -> ProgramSpec {
        ProgramSpec(
            name: "Starter", goal: "strength", weeks: 8, deload: deload,
            days: [ProgramDay(dayKey: "squat", name: "Squat", weekday: .mon, prescriptions: [squat])])
    }

    @Test("a deload week takes a set off and 10% of the weight")
    func deloaded() {
        let lighter = PlanWeek.prescription(squat, deload: PlanDeload(weeks: [4]), gym: .standard)
        #expect(lighter.sets == 3)
        #expect(lighter.target == .load(lb: 225))
        var hard = squat
        hard.rpe = WireRange(min: 8, max: 9)
        let easier = PlanWeek.prescription(hard, deload: PlanDeload(weeks: [4]), gym: .standard)
        #expect(easier.rpe == WireRange(min: 6, max: 6))
    }

    @Test("a deload week's weight is one the lifter's own plates make")
    func ownPlates() {
        var gym = GymInput.standard
        gym.barLb = 40
        gym.platesLb = [45, 25, 10]
        var bench = squat
        bench.target = .load(lb: 195)
        let deload = PlanDeload(weeks: [4])
        #expect(PlanWeek.prescription(bench, deload: deload, gym: .standard).target == .load(lb: 175))
        #expect(PlanWeek.prescription(bench, deload: deload, gym: gym).target == .load(lb: 180))
    }

    @Test("a normal week is unchanged")
    func normal() {
        #expect(PlanWeek.prescription(squat, deload: nil, gym: .standard) == squat)
        #expect(PlanWeek.deload(in: plan(deload: PlanDeload(weeks: [4, 8])), week: 3) == nil)
    }

    @Test("the note says what the deload does, or when the next one is")
    func note() {
        let spec = plan(deload: PlanDeload(weeks: [4, 8]))
        #expect(PlanWeek.note(spec, week: 4) == "One set fewer and lighter weights this week.")
        #expect(PlanWeek.note(spec, week: 5) == "Week 8 is the next deload.")
        #expect(PlanWeek.note(spec, week: 8) == "One set fewer and lighter weights this week.")
        #expect(PlanWeek.note(plan(deload: nil), week: 2) == nil)
    }
}
