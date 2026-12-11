import Testing

@testable import Training

@Suite("e1RM")
struct E1RMTests {
    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        struct Expected: Decodable, Sendable {
            let e1rmLb: Double?
            let rpeAssumed: Bool?
            let skipped: E1RM.Skip?
        }

        let name: String
        let tracking: Tracking
        let loadingType: LoadingType
        let bodyweightLb: Double?
        let set: SetInput
        let expected: Expected

        var testDescription: String { name }
    }

    static let loaded = loadFixture("e1rm", as: Cases<Case>.self)
    static let cases = (try? loaded.get().cases) ?? []

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 20)
    }

    @Test("matches e1rm.json", arguments: cases)
    func matchesFixture(_ c: Case) {
        let result = E1RM.estimate(
            c.set, tracking: c.tracking, loadingType: c.loadingType, bodyweightLb: c.bodyweightLb)
        switch result {
        case .success(let estimate):
            #expect(estimate.e1rmLb == c.expected.e1rmLb)
            #expect(estimate.rpeAssumed == c.expected.rpeAssumed)
        case .failure(let skip):
            #expect(skip == c.expected.skipped)
        }
    }

    @Test("a session's e1RM is its best set, warm-ups ignored")
    func bestSet() {
        let sets = [
            SetInput(type: .warmup, loadLb: 225, reps: 5, rpe: nil),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
            SetInput(type: .working, loadLb: 185, reps: 6, rpe: 9),
        ]
        let best = E1RM.best(sets, tracking: .weightReps, loadingType: .barbell)
        #expect(best?.e1rmLb == 247)
        #expect(best?.setIndex == 1)
    }

    @Test("loadForReps inverts epley")
    func inverse() {
        let load = E1RM.loadForReps(e1rmLb: 247, reps: 8, rir: 2)
        #expect(abs(load - 185.25) < 0.01)
        #expect(E1RM.loadForReps(e1rmLb: 300, reps: 1, rir: 0) == 300)
    }
}
