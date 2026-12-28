import Testing

@testable import Training

@Suite("How a max moves after four weeks")
struct MaxStepTests {
    private static let size = MaxStep.Size(up: 10, round: 5)

    private static func session(week: Int, load: Double, reps: Int, did: [Int]) -> MaxStep.Session {
        MaxStep.Session(
            week: week, maxLb: 315, loadLb: load, reps: reps,
            sets: [SetInput(type: .warmup, loadLb: 135, reps: 2, rpe: nil)]
                + did.map { SetInput(type: .working, loadLb: load, reps: $0, rpe: nil) })
    }

    private static let made = [
        session(week: 1, load: 235, reps: 5, did: [5, 5, 5]), session(week: 2, load: 250, reps: 4, did: [4, 4, 4]),
        session(week: 3, load: 265, reps: 3, did: [3, 3, 5]),
    ]
    private static let short = [session(week: 3, load: 265, reps: 3, did: [3, 2, 2])]

    @Test("every rep made: one step up, and extra reps are only a best to beat")
    func up() {
        let step = MaxStep(maxLb: 315, size: Self.size, sessions: Self.made, heaviest: 3)
        #expect(step.to == 325)
        #expect(step.reason == .made)
        #expect(step.pastPlan == MaxStep.Extra(loadLb: 265, reps: 5, planned: 3))
    }

    @Test("sets planned at their own weights are each held to their own, never to the heaviest")
    func eachSet() {
        func session(_ heavyReps: Int) -> MaxStep.Session {
            MaxStep.Session(
                week: 3, maxLb: 315, loadLb: 295, reps: 1,
                sets: [(235, 5), (265, 3), (295, heavyReps)].map {
                    SetInput(type: .working, loadLb: $0.0, reps: $0.1, rpe: nil)
                },
                planned: [.init(loadLb: 235, reps: 5), .init(loadLb: 265, reps: 3), .init(loadLb: 295, reps: 1)])
        }
        let made = MaxStep(maxLb: 315, size: Self.size, sessions: [session(3)], heaviest: 3)
        #expect(made.reason == .made)
        #expect(made.pastPlan == MaxStep.Extra(loadLb: 295, reps: 3, planned: 1))
        #expect(MaxStep(maxLb: 315, size: Self.size, sessions: [session(0)], heaviest: 3).reason == .missed(week: 3))
    }

    @Test("a missed rep: it stays")
    func missed() {
        let step = MaxStep(maxLb: 315, size: Self.size, sessions: Self.short, heaviest: 3)
        #expect(step.to == 315)
        #expect(step.reason == .missed(week: 3))
    }

    @Test("missed again at the same max: 5% down, rounded down")
    func stuck() {
        let step = MaxStep(maxLb: 315, size: Self.size, sessions: Self.short, heaviest: 3, before: Self.short)
        #expect(step.to == 295)
        #expect(step.reason == .stuck(week: 3))
        // A miss at another max was already answered.
        var other = Self.session(week: 3, load: 280, reps: 3, did: [2])
        other.maxLb = 335
        #expect(MaxStep(maxLb: 315, size: Self.size, sessions: Self.short, heaviest: 3, before: [other]).to == 315)
    }

    @Test("a set done lighter than planned counts as a miss")
    func lighter() {
        var session = Self.session(week: 3, load: 265, reps: 3, did: [3, 3])
        session.sets.append(SetInput(type: .working, loadLb: 245, reps: 3, rpe: nil))
        #expect(MaxStep(maxLb: 315, size: Self.size, sessions: [session], heaviest: 3).to == 315)
    }

    @Test("sets taken heavier than planned are a miss only when they were worth less than the plan")
    func heavier() {
        func reason(_ reps: Int) -> MaxStep.Reason {
            var session = Self.session(week: 3, load: 265, reps: 3, did: [5])
            session.sets.append(SetInput(type: .working, loadLb: 275, reps: reps, rpe: nil))
            return MaxStep(maxLb: 315, size: Self.size, sessions: [session], heaviest: 3).reason
        }
        #expect(reason(3) == .made)
        #expect(reason(2) == .made)
        #expect(reason(1) == .missed(week: 3))
        #expect(reason(0) == .missed(week: 3))
    }

    @Test("without the heaviest week, it stays and nothing is called a miss")
    func notDone() {
        let step = MaxStep(maxLb: 315, size: Self.size, sessions: Array(Self.made.prefix(2)), heaviest: 3)
        #expect(step.to == 315)
        #expect(step.reason == .notDone)
    }

    @Test("rounding down holds for a whole number of kilograms")
    func kilograms() {
        let plate = 2.5 * 2.204_622_621_8
        #expect(abs(MaxStep.down(140 * 2.204_622_621_8, to: plate) - 140 * 2.204_622_621_8) < 0.001)
    }
}
