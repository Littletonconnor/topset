import DesignSystem
import Testing

@testable import Logging

@MainActor
@Suite("Leaving a finished lift")
struct LiveWorkoutScreenLeaveTests {
    @Test("a new best holds the page longest, a missing effort for a moment, anything else moves on")
    func pause() {
        #expect(LiveWorkoutScreen.pause(after: .newBest, asksRPE: false) == .seconds(2.5))
        #expect(LiveWorkoutScreen.pause(after: .liftDone, asksRPE: true) == .seconds(2))
        #expect(LiveWorkoutScreen.pause(after: .liftDone, asksRPE: false) == nil)
    }
}
