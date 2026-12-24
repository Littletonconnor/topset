import Contracts
import Testing
import Training

@testable import Store

@Suite("Filling a gap in the program")
struct CoachFixerGapsTests {
    private static func plan(_ days: [[String]]) -> ProgramSpec {
        ProgramSpec(
            name: "Mine", goal: "muscle", weeks: 6, deload: nil,
            days: days.enumerated().map { index, ids in
                ProgramDay(
                    dayKey: "d\(index)", name: "Day \(index + 1)", weekday: nil,
                    prescriptions: ids.enumerated().map { slot, id in
                        Prescription(
                            slotKey: "d\(index).\(slot)", exerciseID: id, sets: 3, reps: WireRange(min: 8, max: 12),
                            target: .rpe, rpe: WireRange(min: 8, max: 9), restSeconds: 120)
                    })
            })
    }

    private static let plan = plan([
        ["back-squat", "seated-leg-curl"], ["barbell-bench-press", "triceps-rope-pushdown"],
        ["barbell-row", "dumbbell-curl"],
    ])

    private func fixer(_ plan: ProgramSpec = plan, kit: Set<String> = Gym.commercialKit) -> CoachFixer {
        CoachFixer(
            plan: plan, fit: .init(experience: .intermediate, weekdays: [], kit: kit), slots: [], lighterSoon: false)
    }

    private func answer(_ job: MuscleJob) -> CoachAnswer {
        var answer = CoachAnswer(kind: .gap, key: "gap:\(job.rawValue)")
        answer.job = job
        answer.group = job.group
        return answer
    }

    @Test("a pushdown makes way for an overhead extension, and the sets stay the same")
    func overhead() throws {
        let gap = answer(.tricepsOverhead)
        let fix = try #require(fixer().fix(for: gap))
        #expect(fix.step == .swap(to: "overhead-cable-triceps-extension"))
        let slot = try #require(try Self.plan.applying(fix.changes).prescription("d1.1"))
        #expect(slot.exerciseID == "overhead-cable-triceps-extension")
        #expect(slot.sets == 3)
        let words = CoachText.fix(CoachAdvice(gap, fix: fix))
        #expect(words.detail == "In place of \(Catalog.name("triceps-rope-pushdown")) · Day 2")
    }

    @Test("a missing job gets 3 sets of its own on a day that suits it")
    func ownLift() throws {
        let fix = try #require(fixer().fix(for: answer(.kneeExtension)))
        guard case .addLift(let lift) = fix.step else { throw Failure.wrongStep }
        #expect(lift.exerciseID == "leg-extension")
        #expect(lift.sets == 3)
        #expect(fix.days.map(\.name) == ["Day 1"])
    }

    @Test("no fix when the gym has no lift for the job, or the muscle is at the top of its range")
    func noFix() {
        #expect(fixer(kit: ["dumbbell", "bench"]).fix(for: answer(.verticalPull)) == nil)
        let full = Self.plan([Array(repeating: "back-squat", count: 6), ["romanian-deadlift"], ["barbell-row"]])
        #expect(fixer(full).fix(for: answer(.kneeExtension)) == nil)
    }

    @Test("gaps are for lifters past their first year on three days or more")
    func whoGetsAsked() {
        #expect(CoachFixer.gaps(in: Self.plan, for: .intermediate).first == .hinge)
        #expect(CoachFixer.gaps(in: Self.plan, for: .new).isEmpty)
        var short = Self.plan
        short.days.removeLast()
        #expect(CoachFixer.gaps(in: short, for: .intermediate).isEmpty)
    }

    @Test("every job has a lift that does it, and words of its own", arguments: MuscleJob.allCases)
    func everyJob(_ job: MuscleJob) throws {
        let id = try #require(CoachFixer.jobLifts[job])
        #expect(CoachFixer.group(of: id) == job.group)
        let bare = Self.plan([["calf-raise-nothing"]])
        #expect(CoachFixer(plan: bare, fit: fixer().fit, slots: [], lighterSoon: false).fix(for: answer(job)) != nil)
        let gap = answer(job)
        #expect(CoachText.title(gap).hasPrefix("Your "))
        #expect(CoachText.title(gap).count <= 40)
        #expect(!CoachText.detail(gap).isEmpty && !CoachText.lead(gap).isEmpty)
    }

    private enum Failure: Error { case wrongStep }
}
