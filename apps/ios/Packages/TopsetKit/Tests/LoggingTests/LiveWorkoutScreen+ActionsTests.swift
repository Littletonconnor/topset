import Testing

@testable import Logging

@Suite("Live workout finish")
struct LiveWorkoutScreenActionsTests {
    @Test("Finish says how many sets have no RPE and why adding it helps")
    func rpeMessage() {
        #expect(
            LiveWorkoutScreen.rpeMessage(missing: 1)
                == "1 set has no RPE. Adding it lets next time's weights match how today felt.")
        #expect(
            LiveWorkoutScreen.rpeMessage(missing: 3)
                == "3 sets have no RPE. Adding them lets next time's weights match how today felt.")
    }
}
