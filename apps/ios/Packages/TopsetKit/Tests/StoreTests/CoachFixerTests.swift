import Contracts
import Testing
import Training

@testable import Store

@Suite("The coach's fixes")
struct CoachFixerTests {
    /// Upper on Tuesday and Friday, lower on Monday: bench once a week, nothing for side delts.
    private static let plan = ProgramSpec(
        name: "Upper Lower", goal: "muscle", weeks: 6, deload: PlanDeload(weeks: [6]),
        days: [
            ProgramDay(
                dayKey: "lower", name: "Lower", weekday: .mon,
                prescriptions: [lift("lower.1", "back-squat"), lift("lower.2", "romanian-deadlift")]),
            ProgramDay(
                dayKey: "upper-a", name: "Upper A", weekday: .tue,
                prescriptions: [lift("upper-a.1", "barbell-bench-press"), lift("upper-a.2", "barbell-row")]),
            ProgramDay(
                dayKey: "upper-b", name: "Upper B", weekday: .fri,
                prescriptions: [lift("upper-b.1", "overhead-press"), lift("upper-b.2", "lat-pulldown")]),
        ])

    private static func lift(_ key: String, _ id: String, rpe: Double? = 7, rest: Int = 120) -> Prescription {
        Prescription(
            slotKey: key, exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8), target: .load(lb: 185),
            rpe: rpe.map { WireRange(min: $0, max: $0) }, restSeconds: rest, stepLb: 5)
    }

    private func fixer(
        _ plan: ProgramSpec = plan, avoid: Set<String> = [], kit: Set<String> = Gym.commercialKit,
        lighterSoon: Bool = false
    ) -> CoachFixer {
        let slots = plan.days.flatMap { day in
            day.prescriptions.compactMap { slot -> ReviewSlot? in
                guard let exercise = Catalog.exercise(slot.exerciseID) else { return nil }
                return ReviewSlot(
                    dayKey: day.dayKey, slotKey: slot.slotKey, exerciseId: slot.exerciseID, sets: slot.sets,
                    reps: nil, rpe: nil, scheme: .straight, group: CoachFixer.group(of: slot.exerciseID),
                    mechanic: exercise.mechanic,
                    exercise: .init(loadingType: exercise.loadingType, tracking: exercise.tracking), history: [],
                    blocksAtRange: 1)
            }
        }
        return CoachFixer(
            plan: plan, fit: .init(experience: .intermediate, weekdays: [.mon, .tue, .fri], kit: kit, avoid: avoid),
            slots: slots, lighterSoon: lighterSoon)
    }

    private func answer(
        _ kind: CoachAnswer.Kind, group: MuscleGroup? = nil, lift: String? = nil,
        sets: (from: Double, to: Double)? = nil
    ) -> CoachAnswer {
        var answer = CoachAnswer(kind: kind, key: kind.rawValue)
        answer.group = group
        answer.exerciseId = lift
        answer.from = sets?.from
        answer.to = sets?.to
        return answer
    }

    @Test("a chest 4 sets short gets a new press on the upper day with none, and the program takes it")
    func newLift() throws {
        let fix = try #require(
            fixer().fix(for: answer(.moreSets, group: .chest, lift: "barbell-bench-press", sets: (6, 10))))
        guard case .addLift(let lift) = fix.step else { throw Failure.wrongStep }
        #expect(lift.exerciseID == "incline-dumbbell-bench-press")
        #expect(lift.sets == 4)
        #expect(fix.days == [CoachFix.Day(name: "Upper B", weekday: .fri)])
        #expect(fix.minutes > 0)
        let edited = try Self.plan.applying(fix.changes)
        #expect(edited.days[2].prescriptions.count == 3)
        #expect(edited.days[1] == Self.plan.days[1])
    }

    @Test("2 more sets go on the lifts already there")
    func fewSets() throws {
        let fix = try #require(
            fixer().fix(for: answer(.moreSets, group: .chest, lift: "barbell-bench-press", sets: (10, 12))))
        #expect(fix.step == .addSets(2))
        #expect(try Self.plan.applying(fix.changes).prescription("upper-a.1")?.sets == 5)
        #expect(fix.days.map(\.name) == ["Upper A"])
    }

    @Test("a missed muscle gets its own lift twice a week, on the upper days")
    func missed() throws {
        var missed = answer(.missed)
        missed.muscle = .sideDelts
        let fix = try #require(fixer().fix(for: missed))
        guard case .addLift(let lift) = fix.step else { throw Failure.wrongStep }
        #expect(Catalog.exercise(lift.exerciseID)?.primaryMuscles.first == "side_delts")
        #expect(fix.days.map(\.name) == ["Upper A", "Upper B"])
        let edited = try Self.plan.applying(fix.changes)
        #expect(edited.days.map(\.prescriptions.count) == [2, 3, 3])
        #expect(Set(edited.days.flatMap(\.prescriptions).map(\.slotKey)).count == 8)
    }

    @Test("a lift a limit points away from gives way to one it doesn't, with a weight of its own")
    func limit() throws {
        let avoid: Set<String> = ["vertical_push", "upright_row", "dip", "olympic"]
        let fix = try #require(fixer(avoid: avoid).fix(for: answer(.limit, lift: "overhead-press")))
        guard case .swap(let id) = fix.step else { throw Failure.wrongStep }
        let new = try #require(Catalog.exercise(id))
        #expect(!avoid.contains(new.movementPattern ?? ""))
        #expect(CoachFixer.group(of: id) == .shoulders)
        let slot = try #require(try Self.plan.applying(fix.changes).prescription("upper-b.1"))
        #expect(slot.exerciseID == id)
        #expect(slot.target == .rpe)
        #expect(slot.stepLb == nil)
        // A small lift doesn't take a big lift's 6 to 8 reps.
        if new.mechanic == .isolation { #expect(slot.reps == WireRange(min: 10, max: 15)) }
    }

    @Test("a stuck lift swaps for one the gym has and the program doesn't")
    func swap() throws {
        let fix = try #require(
            fixer(kit: ["dumbbell", "bench"]).fix(for: answer(.newLift, lift: "barbell-bench-press")))
        guard case .swap(let id) = fix.step else { throw Failure.wrongStep }
        #expect(id == "dumbbell-bench-press")
        #expect(fix.days.map(\.name) == ["Upper A"])
    }

    @Test("stopping early raises the effort on the muscle's easy sets only")
    func effort() throws {
        var plan = Self.plan
        plan.days[2].prescriptions[1] = Self.lift("upper-b.2", "lat-pulldown", rpe: 9)
        let fix = try #require(fixer(plan).fix(for: answer(.stoppingEarly, group: .back)))
        let edited = try plan.applying(fix.changes)
        #expect(edited.prescription("upper-a.2")?.rpe == WireRange(min: 8, max: 9))
        #expect(edited.prescription("upper-b.2")?.rpe == WireRange(min: 9, max: 9))
        #expect(edited.prescription("upper-a.1")?.rpe == WireRange(min: 7, max: 7))
        plan.days[1].prescriptions[1].rpe = WireRange(min: 8, max: 8)
        #expect(fixer(plan).fix(for: answer(.stoppingEarly, group: .back)) == nil)
    }

    @Test("short rest lengthens the program's own rest, and is advice when it is already long enough")
    func rest() throws {
        let short = answer(.shortRest, lift: "barbell-bench-press", sets: (80, 180))
        let fix = try #require(fixer().fix(for: short))
        #expect(try Self.plan.applying(fix.changes).prescription("upper-a.1")?.restSeconds == 180)
        var plan = Self.plan
        plan.days[1].prescriptions[0].restSeconds = 180
        let advice = try #require(fixer(plan).fix(for: short))
        #expect(advice.changes.isEmpty)
        #expect(CoachText.button(CoachAdvice(short, fix: advice)) == "Got it")
    }

    @Test("a lighter week is not offered with one already coming")
    func lighter() {
        #expect(fixer().fix(for: answer(.tired))?.step == .lighterWeek)
        #expect(fixer(lighterSoon: true).fix(for: answer(.tired)) == nil)
    }

    @Test("every lift it can add is in the catalog and trains its muscle")
    func extras() {
        for (group, ids) in CoachFixer.extras {
            for id in ids { #expect(CoachFixer.group(of: id) == group, "\(id)") }
        }
        for (muscle, id) in ReadyPrograms.focusLifts {
            #expect(Catalog.exercise(id)?.primaryMuscles.contains(muscle.rawValue) == true, "\(id)")
        }
    }

    private enum Failure: Error { case wrongStep }
}
