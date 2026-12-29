import Testing

@testable import Programs
@testable import Training

@Suite("What a lift gained on a program")
struct BlockRecapRowGainTests {
    private func row(_ from: (Double?, Int), _ to: (Double?, Int)) -> BlockRecap.Row {
        let set = { (load: Double?, reps: Int) in SetInput(type: .working, loadLb: load, reps: reps, rpe: 8) }
        return .init(id: "lift", name: "Lift", from: set(from.0, from.1), to: set(to.0, to.1))
    }

    @Test("more weight, more reps at the same weight, and reps on a lift without weight")
    func gains() {
        #expect(row((225, 5), (240, 5)).gain == ("15 lb", "225 × 5"))
        #expect(row((225, 5), (240, 5)).best == "240 × 5")
        #expect(row((225, 5), (225, 6)).gain == ("1 rep", "225 × 5"))
        #expect(row((nil, 8), (nil, 11)).gain == ("3 reps", "8 reps"))
        #expect(row((nil, 8), (nil, 11)).best == "11 reps")
    }
}
