import Foundation
import Testing

@testable import Activities

@Suite("Workout activity")
struct WorkoutActivityAttributesTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func state(restEndsAt: Date?) -> WorkoutActivityAttributes.ContentState {
        .init(
            name: "Push A", setsDone: 4, setsTotal: 15, next: "Bench 185 × 8", nextExerciseID: "barbell-bench-press",
            restEndsAt: restEndsAt, restSeconds: 150)
    }

    @Test("the rest span runs from its start to its end while it is running")
    func restSpan() {
        let span = state(restEndsAt: now.addingTimeInterval(100)).rest(at: now)
        #expect(span == now.addingTimeInterval(-50)...now.addingTimeInterval(100))
        #expect(state(restEndsAt: now.addingTimeInterval(-1)).rest(at: now) == nil)
        #expect(state(restEndsAt: nil).rest(at: now) == nil)
    }

    @Test("its content stays far under ActivityKit's 4 KB")
    func small() throws {
        let data = try JSONEncoder().encode(state(restEndsAt: now))
        #expect(data.count < 1024)
        #expect(state(restEndsAt: nil).progressText == "4 of 15 sets")
    }
}
