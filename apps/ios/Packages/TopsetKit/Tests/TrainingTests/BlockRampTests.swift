import Testing

@testable import Training

@Suite("Block ramp")
struct BlockRampTests {
    struct Document: Decodable, Sendable {
        let rpe: [RpeCase]
        let met: [MetCase]
        let sets: [SetsCase]
        let plans: [PlanCase]
    }

    struct PlanCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let prescriptions: [BlockRamp.Prescription]
        let exercises: [String: BlockRamp.Exercise]
        let at: BlockRamp.Week
        let logged: [String: [String: [SetInput]]]
        let expected: [String: BlockRamp.Ramped]

        var testDescription: String { name }
    }

    struct RpeCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let rpe: Bounds
        let lift: BlockRamp.Lift
        let at: BlockRamp.Week
        let expected: Bounds

        var testDescription: String { name }
    }

    struct Target: Decodable, Sendable {
        let reps: Bounds?
        let rpe: Bounds?
    }

    struct MetCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let target: Target
        let sets: [SetInput]
        let expected: Bool

        var testDescription: String { name }
    }

    struct SetsCase: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let slots: [BlockRamp.Slot]
        let met: [[String]]
        let cap: Double
        let expected: [String: Int]

        var testDescription: String { name }
    }

    static let loaded = loadFixture("block-ramp", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().rpe.count > 2)
    }

    @Test("RPE ramps match block-ramp.json", arguments: document?.rpe ?? [])
    func rpe(_ testCase: RpeCase) {
        #expect(BlockRamp.rpe(testCase.rpe, lift: testCase.lift, at: testCase.at) == testCase.expected)
    }

    @Test("met targets match block-ramp.json", arguments: document?.met ?? [])
    func met(_ testCase: MetCase) {
        #expect(
            BlockRamp.met(reps: testCase.target.reps, rpe: testCase.target.rpe, sets: testCase.sets)
                == testCase.expected)
    }

    @Test("ramped weeks match block-ramp.json", arguments: document?.plans ?? [])
    func plan(_ testCase: PlanCase) {
        let exercises = testCase.exercises
        let logged = testCase.logged
        let input = BlockRamp.PlanInput(
            prescriptions: testCase.prescriptions, at: testCase.at, exercise: { exercises[$0] },
            logged: { week, slot in logged[String(week)]?[slot] })
        #expect(BlockRamp.plan(input) == testCase.expected)
        #expect(BlockRamp.plan(input, met: BlockRamp.metWeeks(input)) == testCase.expected)
    }

    @Test("set ramps match block-ramp.json", arguments: document?.sets ?? [])
    func sets(_ testCase: SetsCase) {
        #expect(BlockRamp.sets(slots: testCase.slots, met: testCase.met, cap: testCase.cap) == testCase.expected)
    }
}
