import Testing

@testable import Training

@Suite("e1RM")
struct E1RMTests {
    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        struct Expected: Decodable, Sendable {
            let e1rmLb: Double?
            /// Absent when the set is skipped, so it reads as false there.
            let rpeAssumed: Bool
            let skipped: E1RM.Skip?

            init(from decoder: any Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                e1rmLb = try container.decodeIfPresent(Double.self, forKey: .e1rmLb)
                rpeAssumed = try container.decodeIfPresent(Bool.self, forKey: .rpeAssumed) ?? false
                skipped = try container.decodeIfPresent(E1RM.Skip.self, forKey: .skipped)
            }

            private enum CodingKeys: String, CodingKey {
                case e1rmLb, rpeAssumed, skipped
            }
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
    func matchesFixture(_ testCase: Case) {
        let result = E1RM.estimate(
            testCase.set, tracking: testCase.tracking, loadingType: testCase.loadingType,
            bodyweightLb: testCase.bodyweightLb)
        switch result {
        case .success(let estimate):
            #expect(estimate.e1rmLb == testCase.expected.e1rmLb)
            #expect(estimate.rpeAssumed == testCase.expected.rpeAssumed)
        case .failure(let skip):
            #expect(skip == testCase.expected.skipped)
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
