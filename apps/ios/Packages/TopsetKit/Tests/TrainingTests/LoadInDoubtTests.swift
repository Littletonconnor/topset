import Testing

@testable import Training

@Suite("Loads that look mistyped")
struct LoadInDoubtTests {
    struct Row: Decodable, Sendable {
        let type: SetType
        let loadLb: Double?
        let reps: Int?
        let rpe: Double?
        let loadInDoubt: Bool
    }

    struct Counted: Decodable, Sendable {
        let type: SetType
        let loadLb: Double?
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let sets: [Row]
        let expected: [Counted]

        var testDescription: String { name }
    }

    static let loaded = loadFixture("load-in-doubt", as: Cases<Case>.self)
    static let cases = (try? loaded.get().cases) ?? []
    static let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count == 3)
    }

    @Test("matches load-in-doubt.json", arguments: cases)
    func matchesFixture(_ testCase: Case) {
        let counted = LoadInDoubt.counted(
            testCase.sets.map {
                (SetInput(type: $0.type, loadLb: $0.loadLb, reps: $0.reps, rpe: $0.rpe), $0.loadInDoubt)
            })
        #expect(counted.map(\.type) == testCase.expected.map(\.type))
        #expect(counted.map(\.loadLb) == testCase.expected.map(\.loadLb))
        #expect(counted.map(\.reps) == testCase.sets.map(\.reps))
    }

    private func asks(_ loadLb: Double, reps: Int = 8, bestLb: Double?, traits: ExerciseTraits = bench) -> Bool {
        LoadInDoubt.looksMistyped(
            SetInput(type: .working, loadLb: loadLb, reps: reps, rpe: 8), traits: traits, bestLb: bestLb)
    }

    @Test("a digit too many or a wrong first digit is asked about")
    func mistyped() {
        #expect(asks(1850, bestLb: 247))
        #expect(asks(285, bestLb: 247))
        #expect(asks(1850, reps: 20, bestLb: 247))
    }

    @Test("a great day, a new lift and light dumbbells never are")
    func real() {
        let dumbbell = ExerciseTraits(tracking: .weightReps, loadingType: .dumbbell, laterality: .bilateral)
        #expect(!asks(225, bestLb: 247))
        #expect(!asks(225, bestLb: nil))
        #expect(!asks(20, bestLb: 13, traits: dumbbell))
    }
}
