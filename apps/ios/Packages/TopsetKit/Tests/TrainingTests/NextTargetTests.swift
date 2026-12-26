import Testing

@testable import Training

@Suite("Next target")
struct NextTargetTests {
    static let loaded = loadFixture("progression", as: Cases<Case>.self)
    static let cases = (try? loaded.get().cases) ?? []

    @Test("the shared fixture file has cases")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().cases.count > 20)
    }

    @Test("matches progression.json", arguments: cases)
    func matchesFixture(_ testCase: Case) throws {
        let input = try testCase.input.model()
        let result = nextTarget(input)
        #expect(result == testCase.expected.model(reps: input.prescription.reps))
        #expect(result.because.count <= 80)
    }

    @Test("a long sentence is clipped to 80 characters with an ellipsis")
    func clipping() {
        let long = String(repeating: "word ", count: 30)
        let clipped = clip(long)
        #expect(clipped.count == 80)
        #expect(clipped.hasSuffix("…"))
    }
}

// The fixture's JSON shapes, mapped onto the Swift types.
extension NextTargetTests {
    struct Case: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let input: Input
        let expected: Expected

        var testDescription: String { name }
    }

    struct Rule: Decodable, Sendable {
        let kind: String
        let missLimit: Int?
        let missAction: ProgressionRule.MissAction?
        let fallback: ProgressionRule.Fallback?
    }

    struct TargetJSON: Decodable, Sendable {
        let kind: String
        let loadLb: Double?
        let pct: Double?
        let maxLb: Double?
        let addedLb: Double?
        let seconds: Int?
        let maxSeconds: Int?
        let meters: Double?
        let maxMeters: Double?
        let assistLb: Double?
    }

    struct Prescription: Decodable, Sendable {
        let sets: Int
        let reps: Bounds?
        let rpe: Bounds?
        let target: TargetJSON
        let scheme: Scheme?
        let stepLb: Double?
    }

    struct Exercise: Decodable, Sendable {
        let loadingType: LoadingType
        let tracking: Tracking
        let distanceUnit: DistanceUnit?
    }

    struct Input: Decodable, Sendable {
        let rule: Rule
        let prescription: Prescription
        let exercise: Exercise
        let history: [Exposure]
        let currentLoadLb: Double?
        let e1rmLb: Double?
        let gym: GymInput?
        let steps: LoadSteps?
        let deloadNext: Deload?
        let aiQuietDays: Int?
        let aiName: String?
        let calibrationState: CalibrationState?
        /// Absent in most cases: false.
        let linear: Bool
        /// Absent in most cases: 0.
        let ratingOffset: Double
        let pacePctPerWeek: Double?

        private enum CodingKeys: String, CodingKey {
            case rule, prescription, exercise, history, currentLoadLb, e1rmLb, gym, steps, deloadNext, aiQuietDays
            case aiName, calibrationState, linear, ratingOffset, pacePctPerWeek
        }

        init(from decoder: any Decoder) throws {
            let json = try decoder.container(keyedBy: CodingKeys.self)
            rule = try json.decode(Rule.self, forKey: .rule)
            prescription = try json.decode(Prescription.self, forKey: .prescription)
            exercise = try json.decode(Exercise.self, forKey: .exercise)
            history = try json.decode([Exposure].self, forKey: .history)
            currentLoadLb = try json.decodeIfPresent(Double.self, forKey: .currentLoadLb)
            e1rmLb = try json.decodeIfPresent(Double.self, forKey: .e1rmLb)
            gym = try json.decodeIfPresent(GymInput.self, forKey: .gym)
            steps = try json.decodeIfPresent(LoadSteps.self, forKey: .steps)
            deloadNext = try json.decodeIfPresent(Deload.self, forKey: .deloadNext)
            aiQuietDays = try json.decodeIfPresent(Int.self, forKey: .aiQuietDays)
            aiName = try json.decodeIfPresent(String.self, forKey: .aiName)
            calibrationState = try json.decodeIfPresent(CalibrationState.self, forKey: .calibrationState)
            linear = try json.decodeIfPresent(Bool.self, forKey: .linear) ?? false
            ratingOffset = try json.decodeIfPresent(Double.self, forKey: .ratingOffset) ?? 0
            pacePctPerWeek = try json.decodeIfPresent(Double.self, forKey: .pacePctPerWeek)
        }
    }

    struct Expected: Decodable, Sendable {
        let loadLb: Double?
        let seconds: Bounds?
        let distanceM: Bounds?
        let decision: NextTargetResult.Decision
        let setsDelta: Int
        let because: String
        let ruleApplied: NextTargetResult.RuleApplied
        let firstSets: FirstSets?
        let oneMore: Int?

        func model(reps: Bounds?) -> NextTargetResult {
            NextTargetResult(
                loadLb: loadLb,
                reps: reps,
                seconds: seconds,
                distanceM: distanceM,
                setsDelta: setsDelta,
                decision: decision,
                because: because,
                ruleApplied: ruleApplied,
                firstSets: firstSets,
                oneMore: oneMore
            )
        }
    }

    struct UnknownKind: Error {
        let kind: String
    }
}

extension NextTargetTests.Input {
    func model() throws -> NextTargetInput {
        NextTargetInput(
            rule: try rule.model(),
            prescription: PrescriptionInput(
                sets: prescription.sets,
                reps: prescription.reps,
                rpe: prescription.rpe,
                target: try prescription.target.model(),
                scheme: prescription.scheme ?? .straight,
                stepLb: prescription.stepLb
            ),
            loadingType: exercise.loadingType,
            tracking: exercise.tracking,
            history: history,
            currentLoadLb: currentLoadLb,
            e1rmLb: e1rmLb,
            gym: gym ?? .standard,
            steps: steps ?? .standard,
            deloadNext: deloadNext,
            aiQuietDays: aiQuietDays,
            aiName: aiName,
            calibrationState: calibrationState ?? .calibrated,
            linear: linear,
            distanceUnit: exercise.distanceUnit,
            ratingOffset: ratingOffset,
            pacePctPerWeek: pacePctPerWeek
        )
    }
}

extension NextTargetTests.Rule {
    func model() throws -> ProgressionRule {
        switch kind {
        case "double": .double(missLimit: missLimit ?? 2, missAction: missAction ?? .hold)
        case "fixed": .fixed
        case "ai": .ai(fallback: fallback ?? .double)
        default: throw NextTargetTests.UnknownKind(kind: kind)
        }
    }
}

extension NextTargetTests.TargetJSON {
    func model() throws -> Target {
        switch kind {
        case "load": .load(lb: loadLb ?? 0)
        case "pct_e1rm": .percentOfE1RM(pct ?? 0, maxLb: maxLb)
        case "rpe": .rpe
        case "bodyweight": .bodyweight(addedLb: addedLb)
        case "time": .time(seconds: seconds ?? 0, maxSeconds: maxSeconds, loadLb: loadLb)
        case "distance": .distance(meters: meters ?? 0, maxMeters: maxMeters, loadLb: loadLb, seconds: seconds)
        case "assisted": .assisted(assistLb: assistLb ?? 0)
        default: throw NextTargetTests.UnknownKind(kind: kind)
        }
    }
}
