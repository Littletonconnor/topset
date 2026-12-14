import Contracts
import Testing
import Training

@testable import Store

@Suite("Build it for me")
struct ProgramBuilderTests {
    func input(
        days: [Weekday], minutes: Int? = nil, equipment: Set<GymEquipment> = Set(GymEquipment.allCases),
        experience: Experience = .intermediate
    ) -> ProgramBuilder.Input {
        ProgramBuilder.Input(
            goal: .muscle, experience: experience, weekdays: days, sessionMinutes: minutes, equipment: equipment)
    }

    @Test("the split follows the days: full body, upper/lower, upper/lower and full body, push/pull/legs")
    func splits() throws {
        let three = try #require(ProgramBuilder.build(input(days: [.mon, .wed, .fri])))
        #expect(three.days.map(\.name) == ["Full Body A", "Full Body B", "Full Body C"])
        let four = try #require(ProgramBuilder.build(input(days: [.mon, .tue, .thu, .fri])))
        #expect(four.name == "Upper/Lower")
        #expect(four.days.map(\.weekday) == [.mon, .tue, .thu, .fri])
        let five = try #require(ProgramBuilder.build(input(days: [.mon, .tue, .wed, .thu, .fri])))
        #expect(five.days.last?.name == "Full Body")
        let six = try #require(ProgramBuilder.build(input(days: [.mon, .tue, .wed, .thu, .fri, .sat])))
        #expect(six.name == "Push/Pull/Legs")
        #expect(ProgramBuilder.build(input(days: [])) == nil)
    }

    @Test("five building weeks, then a deload; it ramps, and every slot has a key and an RPE")
    func block() throws {
        let plan = try #require(ProgramBuilder.build(input(days: [.mon, .wed, .fri])))
        #expect(plan.weeks == 6)
        #expect(plan.deload?.weeks == [6])
        #expect(plan.ramp)
        let slots = plan.days.flatMap(\.prescriptions)
        #expect(!slots.isEmpty)
        #expect(slots.allSatisfy { !$0.slotKey.isEmpty && $0.rpe != nil && $0.target == .rpe })
        #expect(slots.allSatisfy { (2...5).contains($0.sets) })
    }

    @Test("a home gym with dumbbells and a bench gets exercises it can load")
    func homeGym() throws {
        let gym: Set<GymEquipment> = [.dumbbell, .bench]
        let plan = try #require(ProgramBuilder.build(input(days: [.mon, .thu], equipment: gym)))
        for slot in plan.days.flatMap(\.prescriptions) {
            let exercise = try #require(Catalog.exercise(slot.exerciseID))
            #expect(ProgramBuilder.canLoad(exercise, with: gym), "\(slot.exerciseID)")
        }
        #expect(plan.days.flatMap(\.prescriptions).contains { $0.exerciseID == "goblet-squat" })
    }

    @Test("a 45-minute session drops isolation work, never the big lifts")
    func shortSessions() throws {
        let long = try #require(ProgramBuilder.build(input(days: [.mon, .tue, .thu, .fri])))
        let short = try #require(ProgramBuilder.build(input(days: [.mon, .tue, .thu, .fri], minutes: 45)))
        for (before, after) in zip(long.days, short.days) {
            let compounds = before.prescriptions.filter { Catalog.exercise($0.exerciseID)?.mechanic == .compound }
            #expect(compounds.allSatisfy { slot in after.prescriptions.contains { $0.exerciseID == slot.exerciseID } })
            #expect(PlanText.sets(in: after) <= PlanText.sets(in: before))
        }
    }

    @Test("weekly sets start by experience: more for an advanced lifter")
    func volume() {
        let split = ProgramBuilder.templates(days: 4)
        let new = ProgramBuilder.setsPerSlot(split, experience: .new)
        let advanced = ProgramBuilder.setsPerSlot(split, experience: .advanced)
        #expect((new["chest"] ?? 0) < (advanced["chest"] ?? 0))
        #expect(new.values.allSatisfy { (2...5).contains($0) })
    }

    @Test("every exercise named in the lists is in the catalog")
    func candidates() {
        for role in ProgramBuilder.Role.allCases {
            for id in role.candidates { #expect(Catalog.exercise(id) != nil, "\(id)") }
        }
    }
}
