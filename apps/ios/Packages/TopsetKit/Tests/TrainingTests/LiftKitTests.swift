import Testing

@testable import Training

@Suite("The gym as one lift meets it")
struct LiftKitTests {
    struct Document: Decodable, Sendable {
        let gyms: [String: GymInput]
        let cases: [Case]
    }

    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let equipment: [String]
        let loadingType: LoadingType
        let tracking: Tracking
        let gym: String
        let sessions: [[Double]]
        let target: Double
        let mode: Loads.SnapMode
        let expected: Double

        var testDescription: String { name }
    }

    static let loaded = loadFixture("lift-gym", as: Document.self)
    static let document = try? loaded.get()

    @Test("matches lift-gym.json", arguments: document?.cases ?? [])
    func matchesFixture(_ testCase: Case) throws {
        let gym = try #require(Self.document?.gyms[testCase.gym])
        let kit = LiftKit(
            equipment: testCase.equipment, loadingType: testCase.loadingType, tracking: testCase.tracking)
        let own = gym.forLift(kit, stack: WeightStack.read(testCase.sessions, gym: gym))
        let snapped = Loads.snap(testCase.target, loadingType: testCase.loadingType, gym: own, mode: testCase.mode)
        #expect(abs(snapped - testCase.expected) < 0.001)
    }

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 25)
    }

    private let curlBar = GymInput.standard.forLift(
        LiftKit(equipment: ["ez_bar"], loadingType: .barbell, tracking: .weightReps))
    private let landmine = GymInput.standard.forLift(
        LiftKit(equipment: ["landmine"], loadingType: .barbell, tracking: .weightReps))

    @Test("a lighter load stops at the bar, but carries on under it for a lifter already there")
    func lighter() {
        #expect(Loads.lighter(25, by: 0.1, loadingType: .barbell, gym: curlBar) == nil)
        #expect(Loads.lighter(30, by: 0.2, loadingType: .barbell, gym: curlBar) == 25)
        #expect(Loads.lighter(20, by: 0.2, loadingType: .barbell, gym: curlBar) == 15)
    }

    @Test("a warm-up is never less than the bar")
    func warmUps() {
        func loads(_ workingLb: Double, _ gym: GymInput) -> [Double] {
            WarmUps.sets(
                .init(
                    workingLb: workingLb, reps: 5, loadingType: .barbell, tracking: .weightReps, mechanic: .compound,
                    fromFloor: false, warm: false, calibrating: false), gym: gym
            ).map(\.loadLb)
        }
        #expect(loads(55, curlBar) == [25, 40])
        #expect(loads(90, landmine) == [35, 52.5, 70])
    }

    @Test("the lightest load is the bar itself, or one small plate on a landmine")
    func lightest() {
        #expect(CalibrationPriors.lightest(loadingType: .barbell, gym: curlBar) == 25)
        #expect(CalibrationPriors.lightest(loadingType: .barbell, gym: landmine) == 2.5)
    }
}
