import Testing

@testable import Training

@Suite("Harder lift")
struct HarderLiftTests {
    struct Document: Decodable, Sendable {
        let cases: [Case]
    }

    struct Done: Decodable, Sendable {
        let name: String
        let localDate: String
        let sets: [RangeFitTests.Lifted]
    }

    struct Input: Decodable, Sendable {
        let loadLb: Double?
        let tried: [Double]
        let harder: [Done]
        let target: RangeFitTests.Target
        let today: String
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let kit: SessionStartTests.Kit
        let expected: HarderLift.Start?

        var testDescription: String { name }
    }

    static let loaded = loadFixture("harder-lift", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 5)
    }

    @Test("starts match harder-lift.json", arguments: document?.cases ?? [])
    func start(_ testCase: Case) {
        let input = testCase.input
        let harder = input.harder.map { lift in
            HarderLift.Done(
                name: lift.name, localDate: lift.localDate,
                sets: lift.sets.map { SetInput(type: .working, loadLb: $0.loadLb, reps: $0.reps, rpe: $0.rpe) })
        }
        let start = HarderLift.start(
            over: input.loadLb, harder: harder,
            on: HarderLift.Day(
                target: RangeFit.Target(reps: input.target.reps, rpeMax: input.target.rpeMax), today: input.today,
                kit: testCase.kit.kit)
        ) { input.tried }
        #expect(start == testCase.expected)
    }

    @Test("Today says it in a few words")
    func short() {
        let start = HarderLift.Start(
            loadLb: 115, because: "", name: "Overhead Press", from: .init(loadLb: 115, reps: 7))
        #expect(start.short == "From your Overhead Press, 115 × 7")
    }
}
