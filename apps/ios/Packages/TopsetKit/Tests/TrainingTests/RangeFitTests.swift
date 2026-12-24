import Testing

@testable import Training

@Suite("Range fit")
struct RangeFitTests {
    struct Document: Decodable, Sendable {
        let cases: [Case]
    }

    struct Lifted: Decodable, Sendable {
        let loadLb: Double
        let reps: Int
        let rpe: Double?
    }

    struct Target: Decodable, Sendable {
        let reps: Bounds
        let rpeMax: Double
    }

    struct Input: Decodable, Sendable {
        let loadLb: Double
        let last: [Lifted]
        let target: Target
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let kit: SessionStartTests.Kit
        let expected: RangeFit.Fit?

        var testDescription: String { name }
    }

    static let loaded = loadFixture("range-fit", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 5)
    }

    @Test("fits match range-fit.json", arguments: document?.cases ?? [])
    func fit(_ testCase: Case) {
        let input = testCase.input
        let fit = RangeFit.fit(
            input.loadLb,
            last: input.last.map { SetInput(type: .working, loadLb: $0.loadLb, reps: $0.reps, rpe: $0.rpe) },
            target: RangeFit.Target(reps: input.target.reps, rpeMax: input.target.rpeMax), kit: testCase.kit.kit)
        #expect(fit == testCase.expected)
    }

    @Test("a warm-up says nothing about strength")
    func warmUp() {
        let fit = RangeFit.fit(
            100, last: [SetInput(type: .warmup, loadLb: 45, reps: 5, rpe: nil)],
            target: RangeFit.Target(reps: Bounds(min: 8, max: 10), rpeMax: 8), kit: InSession.Kit(.barbell, .standard))
        #expect(fit == nil)
    }
}
