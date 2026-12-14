import Testing
import Training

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
        entry.fill(SetInput(type: .working, loadLb: 185, reps: 8, rpe: nil))
        #expect(entry.loadLb == 185)
        #expect(entry.repCount == 8)
        entry.press(.digit(1))
        #expect(entry.weight == "1")
    }

    @Test("a hold's time fills m:ss from the right")
    func timed() {
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        var entry = SetEntry(SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil), columns: plank, field: .time)
        for key: SetEntry.Key in [.digit(1), .digit(3), .digit(0)] { entry.press(key) }
        #expect(entry.durationS == 90)
        #expect(entry.timeText == "1:30")
        #expect(entry.isComplete(needsWeight: false))
        entry.press(.point)
        #expect(entry.timeText == "1:30")
    }

    @Test("a plank logged before time had a field opens on its seconds")
    func legacyTimed() {
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        let entry = SetEntry(SetInput(type: .working, loadLb: nil, reps: 45, rpe: nil), columns: plank, field: .time)
        #expect(entry.durationS == 45)
        #expect(entry.repCount == nil)
    }

    @Test("a carry types its distance in yards and stores metres")
    func carry() {
        let carry = SetColumns(tracking: .weightDistance, loadMode: .weight, scale: .short)
        var entry = SetEntry(
            SetInput(type: .working, loadLb: 70, reps: nil, rpe: nil, distanceM: 36.576), columns: carry,
            field: .distance)
        #expect(entry.distance == "40")
        for key: SetEntry.Key in [.digit(5), .digit(0)] { entry.press(key) }
        #expect(entry.distanceM == 50 * DistanceSymbol.metresPerYard)
        #expect(entry.next(asksRPE: true) == .rpe)
    }

    @Test("a set is ready to log with reps above zero and a weight when it needs one")
    func complete() {
        #expect(!SetEntry(loadLb: nil, reps: 5).isComplete(needsWeight: true))
        #expect(SetEntry(loadLb: nil, reps: 5).isComplete(needsWeight: false))
        #expect(!SetEntry(loadLb: 135, reps: 0).isComplete(needsWeight: true))
        #expect(SetEntry(loadLb: 135, reps: 5).isComplete(needsWeight: true))
    }

    @Test("on RPE the keys type the RPE, and only a whole 6 to 10 counts")
    func typesRPE() {
        var entry = SetEntry(loadLb: 235, reps: 6, rpe: 7, field: .rpe)
        entry.press(.digit(9))
        #expect(entry.rpe == 9)
        entry.focus(.rpe)
        entry.press(.digit(1))
        #expect(entry.rpe == nil)
        entry.press(.digit(0))
        #expect(entry.rpe == 10)
        entry.press(.digit(1))
        #expect(entry.rpe == 10)
        #expect(entry.loadLb == 235)
        #expect(entry.repCount == 6)
    }

    @Test("tapping the picked RPE chip clears it")
    func pickRPE() {
        var entry = SetEntry(loadLb: 235, reps: 6)
        entry.pick(rpe: 8)
        #expect(entry.rpe == 8)
        entry.pick(rpe: 8)
        #expect(entry.rpe == nil)
    }

    @Test("Next moves weight, reps, then RPE when it's asked")
    func nextField() {
        var entry = SetEntry(loadLb: nil, reps: nil)
        #expect(entry.next(asksRPE: true) == .reps)
        entry.focus(.reps)
        #expect(entry.next(asksRPE: true) == .rpe)
        #expect(entry.next(asksRPE: false) == nil)
        entry.focus(.rpe)
        #expect(entry.next(asksRPE: true) == nil)
    }

    @Test("a chip fills the focused field and Clear empties it")
    func chipsAndClear() {
        var entry = SetEntry(loadLb: 235, reps: 4)
        entry.set(240)
        #expect(entry.loadLb == 240)
        entry.press(.digit(5))
        #expect(entry.weight == "5")
        entry.clear()
        #expect(entry.weight.isEmpty)
        entry.focus(.reps)
        entry.set(6)
        #expect(entry.repCount == 6)
    }
}
