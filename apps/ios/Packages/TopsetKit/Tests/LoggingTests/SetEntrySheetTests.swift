import Testing
import Training

@testable import Logging

@Suite("Set entry sheet")
struct SetEntrySheetTests {
    @Test("tapping a set's RPE opens the keypad on RPE")
    func opensOnRPE() {
        #expect(SetEntrySheet.opening(.rpe, fields: [.weight, .reps], asksRPE: true) == .rpe)
    }

    @Test("a set that takes no RPE or no weight opens on reps")
    func fallsBackToReps() {
        #expect(SetEntrySheet.opening(.rpe, fields: [.weight, .reps], asksRPE: false) == .reps)
        #expect(SetEntrySheet.opening(.weight, fields: [.reps], asksRPE: true) == .reps)
        #expect(SetEntrySheet.opening(.weight, fields: [.weight, .reps], asksRPE: true) == .weight)
    }

    @Test("a hold opens on its time, a rower piece on its distance unless time was tapped")
    func measuredFields() {
        #expect(SetEntrySheet.opening(.weight, fields: [.time], asksRPE: true) == .time)
        #expect(SetEntrySheet.opening(.rpe, fields: [.time], asksRPE: false) == .time)
        #expect(SetEntrySheet.opening(.time, fields: [.distance, .time], asksRPE: true) == .time)
        #expect(SetEntrySheet.opening(.weight, fields: [.distance, .time], asksRPE: true) == .distance)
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
