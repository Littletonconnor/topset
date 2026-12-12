import Testing

@testable import Logging

@Suite("Set entry")
struct SetEntryTests {
    @Test("the first key replaces a pre-filled weight, the next ones append")
    func replacesThenAppends() {
        var entry = SetEntry(loadLb: 235, reps: 6)
        entry.press(.digit(2))
        entry.press(.digit(4))
        entry.press(.digit(0))
        #expect(entry.loadLb == 240)
        #expect(entry.repCount == 6)
    }

    @Test("focusing reps sends keys there and replaces again")
    func focusReps() {
        var entry = SetEntry(loadLb: 235, reps: 6)
        entry.focus(.reps)
        entry.press(.digit(5))
        #expect(entry.repCount == 5)
        #expect(entry.loadLb == 235)
    }

    @Test("a weight takes one decimal place, for 2.5 lb plates")
    func decimal() {
        var entry = SetEntry(loadLb: nil, reps: nil)
        for key: SetEntry.Key in [.digit(1), .digit(3), .digit(2), .point, .digit(5), .digit(5)] { entry.press(key) }
        #expect(entry.weight == "132.5")
        entry.press(.point)
        #expect(entry.weight == "132.5")
    }

    @Test("reps are whole numbers up to 100")
    func repsLimits() {
        var entry = SetEntry(loadLb: nil, reps: nil, field: .reps)
        entry.press(.point)
        #expect(entry.reps.isEmpty)
        for key: SetEntry.Key in [.digit(1), .digit(0), .digit(0), .digit(0)] { entry.press(key) }
        #expect(entry.repCount == 100)
    }

    @Test("weight stops at 2000 lb and drops leading zeros")
    func weightLimits() {
        var entry = SetEntry(loadLb: nil, reps: nil)
        for key: SetEntry.Key in [.digit(0), .digit(2), .digit(0), .digit(0), .digit(0), .digit(1)] { entry.press(key) }
        #expect(entry.weight == "2000")
    }

    @Test("delete removes one digit and never replaces")
    func delete() {
        var entry = SetEntry(loadLb: 225, reps: 5)
        entry.press(.delete)
        #expect(entry.weight == "22")
    }

    @Test("same as the last set fills both numbers")
    func fill() {
        var entry = SetEntry(loadLb: nil, reps: nil)
        entry.fill(loadLb: 185, reps: 8)
        #expect(entry.loadLb == 185)
        #expect(entry.repCount == 8)
        entry.press(.digit(1))
        #expect(entry.weight == "1")
    }
}
