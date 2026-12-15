import Testing
import Training

@testable import Logging

@Suite("Set typing")
struct SetTypingTests {
    @Test("tapping a set's RPE opens the keypad on RPE")
    func opensOnRPE() {
        #expect(SetTyping.opening(.rpe, fields: [.weight, .reps], asksRPE: true) == .rpe)
    }

    @Test("a set that takes no RPE or no weight opens on reps")
    func fallsBackToReps() {
        #expect(SetTyping.opening(.rpe, fields: [.weight, .reps], asksRPE: false) == .reps)
        #expect(SetTyping.opening(.weight, fields: [.reps], asksRPE: true) == .reps)
        #expect(SetTyping.opening(.weight, fields: [.weight, .reps], asksRPE: true) == .weight)
    }

    @Test("a hold opens on its time, a rower piece on its distance unless time was tapped")
    func measuredFields() {
        #expect(SetTyping.opening(.weight, fields: [.time], asksRPE: true) == .time)
        #expect(SetTyping.opening(.rpe, fields: [.time], asksRPE: false) == .time)
        #expect(SetTyping.opening(.time, fields: [.distance, .time], asksRPE: true) == .time)
        #expect(SetTyping.opening(.weight, fields: [.distance, .time], asksRPE: true) == .distance)
    }

    @Test("a set's own RPE stays when the keypad is put away with RPE blank")
    func keepsBlanks() {
        let set = SetInput(type: .working, loadLb: 240, reps: 4, rpe: 8)
        let typed = SetEntry.Values(loadLb: 245, reps: nil, durationS: nil, distanceM: nil, rpe: nil)
        let kept = LiveWorkoutScreen.filled(typed, from: set)
        #expect(kept.loadLb == 245)
        #expect(kept.reps == 4)
        #expect(kept.rpe == 8)
    }
}
