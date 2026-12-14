import Testing

@testable import Training

@Suite("Measures")
struct DistanceUnitTests {
    static let loaded = loadFixture("measures", as: Document.self)
    static let document = try? loaded.get()

    @Test("the shared fixture file loads")
    func fixtureLoads() throws {
        #expect(try Self.loaded.get().sets.count > 3)
    }

    @Test("distances read as measures.json writes them", arguments: document?.distance ?? [])
    func distance(_ testCase: DistanceCase) {
        #expect(testCase.scale.text(testCase.metres, unit: testCase.unit) == testCase.expected)
    }

    @Test("times read as measures.json writes them", arguments: document?.time ?? [])
    func time(_ testCase: TimeCase) {
        #expect(timeText(testCase.seconds) == testCase.expected)
    }

    @Test("paces read as measures.json writes them", arguments: document?.pace ?? [])
    func pace(_ testCase: PaceCase) {
        let piece = Piece(metres: testCase.metres, seconds: testCase.seconds, scale: testCase.scale)
        #expect(piece.paceText(unit: testCase.unit) == testCase.expected)
    }

    @Test("sets read as measures.json writes them", arguments: document?.sets ?? [])
    func set(_ testCase: SetCase) {
        let words = SetWords(tracking: testCase.tracking, scale: testCase.scale) { decimalText($0) }
        let set = SetInput(
            type: .working, loadLb: testCase.set.loadLb, reps: testCase.set.reps, rpe: nil,
            durationS: testCase.set.durationS, distanceM: testCase.set.distanceM)
        #expect(words.text(set) == testCase.expected)
    }

    @Test("a typed distance round-trips to the same shown value")
    func roundTrip() {
        for scale in DistanceUnit.allCases {
            for unit in WeightUnit.allCases {
                #expect(scale.text(scale.metres(fromValue: 40, unit: unit), unit: unit).hasPrefix("40 "))
            }
        }
    }

    @Test("cardio seconds never come from reps")
    func cardioSeconds() {
        let set = SetInput(type: .working, loadLb: nil, reps: 12, rpe: nil)
        #expect(set.seconds(for: .distanceTime) == nil)
        #expect(set.seconds(for: .weightReps) == nil)
    }

    @Test("thousands are grouped the way en-US writes them")
    func grouping() {
        #expect(groupedText(2000) == "2,000")
        #expect(groupedText(1_234_567.5) == "1,234,567.5")
        #expect(groupedText(999) == "999")
    }
}

// The fixture's JSON shapes.
extension DistanceUnitTests {
    struct Document: Decodable, Sendable {
        let distance: [DistanceCase]
        let time: [TimeCase]
        let pace: [PaceCase]
        let sets: [SetCase]
    }

    struct DistanceCase: Decodable, Sendable {
        let metres: Double
        let scale: DistanceUnit
        let unit: WeightUnit
        let expected: String
    }

    struct TimeCase: Decodable, Sendable {
        let seconds: Double
        let expected: String
    }

    struct PaceCase: Decodable, Sendable {
        let metres: Double
        let seconds: Double
        let scale: DistanceUnit
        let unit: WeightUnit
        let expected: String?
    }

    struct SetCase: Decodable, Sendable {
        struct Logged: Decodable, Sendable {
            let loadLb: Double?
            let reps: Int?
            let durationS: Double?
            let distanceM: Double?
        }

        let tracking: Tracking
        let scale: DistanceUnit
        let set: Logged
        let expected: String?
    }
}
