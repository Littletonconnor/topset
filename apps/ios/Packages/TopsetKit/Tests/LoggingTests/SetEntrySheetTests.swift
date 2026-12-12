import Testing
import Training

@testable import Logging

@Suite("Set entry sheet")
struct SetEntrySheetTests {
    @Test("tapping a set's RPE opens the keypad on RPE")
    func opensOnRPE() {
        #expect(SetEntrySheet.opening(.rpe, loadsWeight: true, asksRPE: true) == .rpe)
    }

    @Test("a set that takes no RPE or no weight opens on reps")
    func fallsBackToReps() {
        #expect(SetEntrySheet.opening(.rpe, loadsWeight: true, asksRPE: false) == .reps)
        #expect(SetEntrySheet.opening(.weight, loadsWeight: false, asksRPE: true) == .reps)
        #expect(SetEntrySheet.opening(.weight, loadsWeight: true, asksRPE: true) == .weight)
    }

    @Test("weight chips are plan, last time and the set before, each once")
    func weightChips() {
        let chips = SetEntrySheet.weightShortcuts(
            planned: 240, lastTime: 235, previous: (label: "1", loadLb: 240), loading: .barbell)
        #expect(chips.map(\.value) == [240, 235])
        #expect(chips.map(\.note) == ["plan", "last time"])
    }

    @Test("a first time on a lift offers round starting weights")
    func firstTimeChips() {
        let chips = SetEntrySheet.weightShortcuts(planned: nil, lastTime: nil, previous: nil, loading: .barbell)
        #expect(chips.map(\.value) == [45, 95, 135, 185])
        #expect(SetEntrySheet.weightShortcuts(planned: nil, lastTime: nil, previous: nil, loading: .bodyweight).isEmpty)
    }

    @Test("rep chips are the target range")
    func repChips() {
        #expect(SetEntrySheet.repShortcuts(range: Bounds(min: 4, max: 6)).map(\.value) == [4, 5, 6])
        #expect(SetEntrySheet.repShortcuts(range: Bounds(min: 8, max: 20)).isEmpty)
        #expect(SetEntrySheet.repShortcuts(range: nil).isEmpty)
    }
}
