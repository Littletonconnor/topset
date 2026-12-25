import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Find my program")
struct ReadyProgramTests {
    let four: [Weekday] = [.mon, .tue, .thu, .fri]

    func input(
        days: [Weekday], minutes: Int? = nil, equipment: Set<GymEquipment> = Set(GymEquipment.allCases),
        experience: Experience = .intermediate
    ) -> ReadyProgram.Input {
        ReadyProgram.Input(
            experience: experience, weekdays: days, sessionMinutes: minutes, kit: kit(equipment))
    }

    /// All a gym has when its short list says `equipment`.
    func kit(_ equipment: Set<GymEquipment>) -> Set<String> {
        GymGear.full(equipment.map(\.rawValue), items: EquipmentList.items)
    }

    @Test("every answer opens its own program on the lifter's days, and a new lifter starts with First Full Body")
    func answers() throws {
        let names = try ReadyPrograms.Want.allCases.map {
            try #require(ReadyProgram.make($0, for: input(days: four))).plan.name
        }
        #expect(Set(names).count == ReadyPrograms.Want.allCases.count)
        for want in ReadyPrograms.Want.allCases {
            let first = try #require(ReadyProgram.make(want, for: input(days: four, experience: .new)))
            #expect(first.plan.name == "First Full Body")
        }
        #expect(ReadyProgram.make(.muscle, for: input(days: [])) == nil)
    }

    @Test("five building weeks, then a deload; every slot has a key and an RPE")
    func block() throws {
        for program in ReadyProgram.all where !program.isByPercent {
            let plan = try #require(ReadyProgram.make(program, for: input(days: four))).plan
            #expect(plan.weeks == 6)
            #expect(plan.deload?.weeks == [6])
            #expect(plan.ramp)
            let slots = plan.days.flatMap(\.prescriptions)
            #expect(slots.allSatisfy { !$0.slotKey.isEmpty && $0.rpe != nil && $0.target == .rpe })
            #expect(Set(slots.map(\.slotKey)).count == slots.count)
            #expect(slots.allSatisfy { Catalog.exercise($0.exerciseID) != nil })
        }
    }

    @Test("Strong by Percent runs its four big lifts on a max, four weeks at a time")
    func byPercent() throws {
        let program = try #require(ReadyProgram.all.first { $0.id == "strong-by-percent" })
        let plan = try #require(ReadyProgram.make(program, for: input(days: four))).plan
        #expect(plan.weeks == 8)
        #expect(plan.deload?.weeks == [4, 8])
        #expect(plan.percentLifts == ["back-squat", "barbell-bench-press", "deadlift", "overhead-press"])
        for slot in plan.days.flatMap(\.prescriptions) {
            #expect((slot.target.percent == nil) == (slot.rpe != nil))
            #expect((slot.target.percent == nil) == !slot.amrapLast)
        }
        var short = input(days: four)
        short.weeks = 4
        #expect(ReadyProgram.make(program, for: short)?.plan.deload?.weeks == [4])
    }

    @Test("a gym with no bar gets Strong by Percent on dumbbells, by effort")
    func byPercentWithoutABar() throws {
        let program = try #require(ReadyProgram.all.first { $0.id == "strong-by-percent" })
        let plan = try #require(
            ReadyProgram.make(program, for: input(days: four, equipment: [.dumbbell, .bench, .cable, .machine]))
        ).plan
        #expect(plan.percentLifts.isEmpty)
        #expect(plan.days.flatMap(\.prescriptions).allSatisfy { ($0.reps?.max ?? 0) > ($0.reps?.min ?? 0) })
    }

    @Test("workouts land on the lifter's own days, spaced through the week")
    func weekdays() {
        #expect(ReadyProgram.spread(4, over: four) == four)
        #expect(ReadyProgram.spread(2, over: four) == [.mon, .thu])
        #expect(ReadyProgram.spread(3, over: [.mon, .tue, .wed, .thu, .fri, .sat]) == [.mon, .wed, .fri])
        #expect(ReadyProgram.spread(2, over: [.sat]) == [.mon, .thu])
        for count in 2...6 { #expect(ReadyProgram.usualDays(count).count == count) }
    }

    @Test("a 45-minute workout fits its time and keeps its big lifts")
    func shortWorkouts() throws {
        let long = try #require(ReadyProgram.make(.muscle, for: input(days: four))).plan
        let short = try #require(ReadyProgram.make(.muscle, for: input(days: four, minutes: 45))).plan
        for (before, after) in zip(long.days, short.days) {
            let big = before.prescriptions.filter { Catalog.exercise($0.exerciseID)?.mechanic == .compound }
            #expect(big.allSatisfy { slot in after.prescriptions.contains { $0.exerciseID == slot.exerciseID } })
            #expect(PlanText.minutes(after) <= 45)
        }
    }

    @Test("a home gym with dumbbells and a bench gets lifts it can load")
    func homeGym() throws {
        let gym: Set<GymEquipment> = [.dumbbell, .bench]
        for want in ReadyPrograms.Want.allCases {
            let plan = try #require(ReadyProgram.make(want, for: input(days: four, equipment: gym))).plan
            for slot in plan.days.flatMap(\.prescriptions) {
                let exercise = try #require(Catalog.exercise(slot.exerciseID))
                #expect(GymGear.missing(exercise.equipment, owned: kit(gym)).isEmpty, "\(slot.exerciseID)")
            }
        }
    }

    @Test("lifts that load a sore area are left out, and every day still has work")
    func limits() throws {
        for (area, note) in [("Left shoulder", "no overhead pressing"), ("Right knee", "")] {
            let avoid = Set(Swaps.avoidedPatterns([(area: area, note: note)]))
            #expect(!avoid.isEmpty)
            var sore = input(days: four)
            sore.avoid = avoid
            let plan = try #require(ReadyProgram.make(.muscle, for: sore)).plan
            let patterns = plan.days.flatMap(\.prescriptions).compactMap {
                Catalog.exercise($0.exerciseID)?.movementPattern
            }
            #expect(avoid.isDisjoint(with: patterns))
            #expect(plan.days.allSatisfy { !$0.prescriptions.isEmpty })
        }
    }

    @Test("every lift says why it is there, and its swaps are new to the day and fit the gym")
    func swaps() throws {
        let lifter = input(days: four)
        for program in ReadyProgram.all {
            let plan = try #require(ReadyProgram.make(program, for: lifter)).plan
            for day in plan.days {
                let taken = Set(day.prescriptions.map(\.exerciseID))
                for id in taken {
                    #expect(ReadyProgram.why(id) != nil, "\(id)")
                    let swaps = ReadyProgram.swaps(for: id, in: day, input: lifter)
                    #expect(swaps.count <= 3)
                    #expect(taken.isDisjoint(with: swaps.map(\.id)))
                }
            }
        }
    }
}

extension ReadyProgramTests {
    @Test("a muscle to bring up passes the fit check in every program, and nothing else goes over its range")
    func focus() throws {
        for program in ReadyProgram.all {
            for muscle in input(days: four).using(program).focusChoices {
                var lifter = input(days: four)
                lifter.focus = [muscle]
                let plan = try #require(ReadyProgram.make(program, for: lifter)).plan
                #expect(plan.focus.count == 1)
                let fit = ProgramFit(
                    plan: plan,
                    context: ProgramFit.Context(
                        lifter: ProgramFit.Lifter(
                            weekdays: four.map(\.rawValue), sessionMinutes: nil, experience: .intermediate),
                        gymName: nil))
                let row = try #require(fit.rows.first { $0.check == .focus })
                #expect(row.status == .ok, "\(program.name), \(muscle.name): \(row.detail)")
                let volume = try #require(fit.rows.first { $0.check == .volume })
                #expect(!volume.detail.contains("over"), "\(program.name), \(muscle.name): \(volume.detail)")
            }
        }
    }

    @Test("a short workout keeps the lifts for a muscle being brought up")
    func focusInShortWorkouts() throws {
        var lifter = input(days: four)
        lifter.focus = [.sideDelts]
        let long = try #require(ReadyProgram.make(.muscle, for: lifter)).plan
        lifter.sessionMinutes = 45
        let short = try #require(ReadyProgram.make(.muscle, for: lifter)).plan
        let raises = { (plan: ProgramSpec) in
            plan.days.flatMap(\.prescriptions).filter {
                Catalog.exercise($0.exerciseID)?.primaryMuscles.contains("side_delts") ?? false
            }.count
        }
        #expect(raises(long) > 0)
        #expect(raises(short) == raises(long))
    }

    @Test("the length picked sets the weeks and puts the deload last")
    func length() throws {
        var lifter = input(days: four)
        lifter.weeks = 4
        let plan = try #require(ReadyProgram.make(.muscle, for: lifter)).plan
        #expect(plan.weeks == 4)
        #expect(plan.deload?.weeks == [4])
    }

    @Test("an answer opens its program inside the budget")
    func answerBudget() throws {
        let limit = try Self.budget("ready_program")
        // A home gym and a long week: the most swapping and balancing there is.
        let lifter = input(days: ReadyProgram.usualDays(6), minutes: 45, equipment: [.dumbbell, .bench, .pullupBar])
        let work = { _ = ReadyProgram.make(.muscle, for: lifter) }
        work()
        let clock = ContinuousClock()
        let fastest = try #require((0..<10).map { _ in clock.measure(work) }.min())
        #expect(fastest < .milliseconds(limit), "ready_program took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/Plan/ReadyProgramTests.swift is eight levels below the root.
        for _ in 0..<8 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
