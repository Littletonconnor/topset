import DesignSystem
import Store
import Testing

@testable import Logging

@MainActor
@Suite("The week's bar after a workout")
struct OwnBarAfterWorkoutTests {
    @Test("today's plate waits, then goes on last with its gold band")
    func lands() {
        let week = FinishWeek(
            days: [], planned: 4, deload: false, lifetime: 9,
            plates: [
                .init(name: "Squat", isToday: false, newBest: false),
                .init(name: "Bench", isToday: true, newBest: true),
            ])
        #expect(OwnBarAfterWorkout.plates(week, landed: false) == [.init(color: .blue, name: "Squat")])
        #expect(
            OwnBarAfterWorkout.plates(week, landed: true)
                == [.init(color: .blue, name: "Squat"), .init(color: .blue, name: "Bench", gold: true)])
    }
}
