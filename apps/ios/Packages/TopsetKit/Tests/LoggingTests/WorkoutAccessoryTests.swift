import Testing

@testable import Logging

@Suite("The workout above the tab bar")
struct WorkoutAccessoryTests {
    @MainActor
    @Test("its clock counts hours past the first, as the workout's own does")
    func elapsed() {
        #expect(WorkoutAccessory.elapsed(42 * 60 + 10) == "42:10")
        #expect(WorkoutAccessory.elapsed(3600 + 2 * 60 + 10) == "1:02:10")
        #expect(WorkoutAccessory.elapsed(12 * 3600 + 41 * 60) == "12:41:00")
        #expect(WorkoutAccessory.elapsed(-3) == "0:00")
    }
}
