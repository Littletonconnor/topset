import Testing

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
}
