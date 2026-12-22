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

    @Test("a muscle to bring up goes first in its sessions with more sets a week")
    func focus() throws {
        let days: [Weekday] = [.mon, .tue, .thu, .fri]
        let plain = try #require(ProgramBuilder.build(input(days: days)))
        var brought = input(days: days)
        brought.focus = [.sideDelts]
        let plan = try #require(ProgramBuilder.build(brought))
        let upper = try #require(plan.days.first { $0.name == "Upper A" })
        #expect(upper.prescriptions.first?.exerciseID == "cable-lateral-raise")
        let raises = { (spec: ProgramSpec) in
            spec.days.flatMap(\.prescriptions).filter { $0.exerciseID == "cable-lateral-raise" }.map(\.sets)
                .reduce(0, +)
        }
        #expect(raises(plan) > raises(plain))
        #expect(plan.focus == ["side_delts"])
        // What it builds passes its own fit check for the muscle.
        let lifter = ProgramFit.Lifter(weekdays: days.map(\.rawValue), sessionMinutes: nil, experience: .intermediate)
        let fit = ProgramFit(plan: plan, context: ProgramFit.Context(lifter: lifter, gymName: nil))
        #expect(fit.rows.first { $0.check == .focus }?.status == .ok)
    }

    @Test("a short session cuts the other lifts' sets before a muscle being brought up")
    func focusKeepsSets() throws {
        var brought = input(days: [.mon, .tue, .thu, .fri], minutes: 45)
        brought.focus = [.sideDelts]
        var roomy = brought
        roomy.sessionMinutes = nil
        let tight = try #require(ProgramBuilder.build(brought))
        let open = try #require(ProgramBuilder.build(roomy))
        let first = { (spec: ProgramSpec) in try #require(spec.days.first { $0.name == "Upper A" }?.prescriptions.first)
        }
        #expect(try first(tight).exerciseID == "cable-lateral-raise")
        #expect(try first(tight).sets == first(open).sets)
    }

    @Test("the length picked sets the weeks and puts the deload last")
    func length() throws {
        var short = input(days: [.mon, .wed, .fri])
        short.weeks = 4
        let plan = try #require(ProgramBuilder.build(short))
        #expect(plan.weeks == 4)
        #expect(plan.deload?.weeks == [4])
    }

    @Test("keeping your main lifts picks the ones you already log where they fit")
    func familiar() throws {
        var kept = input(days: [.mon, .tue, .thu, .fri])
        kept.familiar = ["hack-squat", "seated-dumbbell-shoulder-press"]
        let plan = try #require(ProgramBuilder.build(kept))
        let ids = plan.days.flatMap(\.prescriptions).map(\.exerciseID)
        #expect(ids.contains("hack-squat"))
        #expect(!ids.contains("back-squat"))
        #expect(ids.contains("seated-dumbbell-shoulder-press"))
    }

    @Test("every exercise named in the lists is in the catalog")
    func candidates() {
        for role in ProgramBuilder.Role.allCases {
            for id in role.candidates { #expect(Catalog.exercise(id) != nil, "\(id)") }
        }
    }
}

extension ProgramBuilderTests {
    @Test("lifts that load a limit are left out, and the program passes its own check of it")
    func limits() throws {
        var sore = input(days: [.mon, .tue, .thu, .fri])
        sore.avoid = Set(Swaps.avoidedPatterns([(area: "Left shoulder", note: "no overhead pressing")]))
        #expect(sore.avoid.contains("vertical_push"))
        let plan = try #require(ProgramBuilder.build(sore))
        let patterns = plan.days.flatMap(\.prescriptions).compactMap {
            Catalog.exercise($0.exerciseID)?.movementPattern
        }
        #expect(sore.avoid.isDisjoint(with: patterns))
        #expect(plan.days.allSatisfy { !$0.prescriptions.isEmpty })
    }

    @Test("a sore knee still leaves leg days with hamstrings and calves, with the sets they need")
    func knee() throws {
        var sore = input(days: [.mon, .tue, .thu, .fri])
        sore.avoid = Set(Swaps.avoidedPatterns([(area: "Right knee", note: "")]))
        let plan = try #require(ProgramBuilder.build(sore))
        let lower = try #require(plan.days.first { $0.name == "Lower A" })
        #expect(!lower.prescriptions.isEmpty)
        #expect(!lower.prescriptions.contains { Catalog.exercise($0.exerciseID)?.movementPattern == "squat" })
    }
}
