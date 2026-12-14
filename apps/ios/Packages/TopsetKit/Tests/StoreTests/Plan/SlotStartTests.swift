import Contracts
import Testing
import Training

@testable import Store

@Suite("Slot start")
struct SlotStartTests {
    private let eight = WireRange(min: 8, max: 12)
    private let five = WireRange(min: 5, max: 5)

    private func start(_ id: String, reps: WireRange? = nil, loadLb: Double? = nil) throws -> SlotStart {
        let exercise = try #require(Catalog.exercise(id))
        return SlotStart(exercise, reps: reps, fallback: eight, loadLb: loadLb, unit: .pounds)
    }

    @Test("a lift keeps the slot's reps and starts from its history, else effort")
    func lift() throws {
        let bench = try start("barbell-bench-press", reps: five, loadLb: 185)
        #expect(bench.reps == five)
        #expect(bench.target == .load(lb: 185))
        #expect(try start("barbell-bench-press").target == .rpe)
        #expect(try start("barbell-bench-press").reps == eight)
    }

    @Test("a hold aims for 30 to 60 seconds and drops reps")
    func hold() throws {
        let plank = try start("plank", reps: five, loadLb: 45)
        #expect(plank.reps == nil)
        #expect(plank.target == .time(seconds: 30, maxSeconds: 60, loadLb: nil))
        let weighted = try start("weighted-plank", loadLb: 45)
        #expect(weighted.target == .time(seconds: 30, maxSeconds: 60, loadLb: 45))
    }

    @Test("a carry aims for 40 to 60 yards with its load; a rower for one 500 m piece")
    func distance() throws {
        let carry = try start("farmer-s-carry", loadLb: 70)
        #expect(carry.reps == nil)
        guard case .distance(let metres, let most, let load, _) = carry.target else {
            Issue.record("expected a distance")
            return
        }
        #expect(abs(metres - 40 * DistanceSymbol.metresPerYard) < 0.01)
        #expect(abs((most ?? 0) - 60 * DistanceSymbol.metresPerYard) < 0.01)
        #expect(load == 70)
        #expect(try start("rowing-machine", loadLb: 70).target == .distance(meters: 500, maxMeters: nil, loadLb: nil))
    }

    @Test("an assisted lift starts from last time's help")
    func assisted() throws {
        #expect(try start("assisted-pull-up", loadLb: 40).target == .assisted(assistLb: 40))
        #expect(try start("assisted-pull-up").target == .rpe)
    }
}
