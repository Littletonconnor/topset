import Foundation
import Testing

@testable import Activities

@Suite("Workout activity")
struct WorkoutActivityAttributesTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    private let deadlift = WorkoutActivityAttributes.NextSet(
        exercise: "Deadlift", exerciseID: "deadlift", number: 2, count: 3, figure: "315 × 5",
        target: "Target 3–5 reps @ 8", lastTime: "305 × 5 · 5 · 4")

    private func state(
        restEndsAt: Date?, next: WorkoutActivityAttributes.NextSet? = nil, setsTotal: Int = 13
    ) -> WorkoutActivityAttributes.ContentState {
        .init(
            name: "Deadlift", setsDone: 4, setsTotal: setsTotal, next: next ?? deadlift, restEndsAt: restEndsAt,
            restSeconds: 150)
    }

    @Test("the rest span runs from its start to its end while it is running")
    func restSpan() {
        let span = state(restEndsAt: now.addingTimeInterval(100)).rest(at: now)
        #expect(span == now.addingTimeInterval(-50)...now.addingTimeInterval(100))
        #expect(state(restEndsAt: now.addingTimeInterval(-1)).rest(at: now) == nil)
        #expect(state(restEndsAt: nil).rest(at: now) == nil)
    }

    @Test("resting, then rest over for five minutes, then ready for the set")
    func phases() {
        let ends = now.addingTimeInterval(100)
        let resting = state(restEndsAt: ends)
        #expect(resting.phase(at: now) == .resting(now.addingTimeInterval(-50)...ends))
        #expect(resting.phase(at: ends.addingTimeInterval(1)) == .restOver(since: ends))
        #expect(resting.phase(at: ends.addingTimeInterval(301)) == .ready)
        #expect(state(restEndsAt: nil).phase(at: now) == .ready)
    }

    @Test("the system redraws it when the rest runs out and when Rest over ends, and not otherwise")
    func staleDate() {
        let ends = now.addingTimeInterval(100)
        #expect(state(restEndsAt: ends).staleDate(at: now) == ends)
        #expect(state(restEndsAt: nil).staleDate(at: now) == nil)
        let over = now.addingTimeInterval(-5)
        #expect(state(restEndsAt: over).staleDate(at: now) == over.addingTimeInterval(300))
        #expect(state(restEndsAt: now.addingTimeInterval(-301)).staleDate(at: now) == nil)
    }

    @Test("every set logged and no exercises yet are their own phases")
    func ends() {
        var done = state(restEndsAt: now.addingTimeInterval(60))
        done.next = nil
        #expect(done.phase(at: now) == .allLogged)
        let quickStart = WorkoutActivityAttributes.ContentState(
            name: "Workout", setsDone: 0, setsTotal: 0, next: nil, restEndsAt: nil, restSeconds: 0)
        #expect(quickStart.isEmpty)
        #expect(quickStart.phase(at: now) == .empty)
    }

    @Test("reads like the workout page")
    func text() {
        let ready = state(restEndsAt: nil)
        #expect(ready.eyebrow == "Deadlift · 4 of 13 sets")
        #expect(ready.logTitle == "Log set 2")
        #expect(deadlift.title == "Deadlift · set 2 of 3")
        var warmUp = deadlift
        warmUp.number = nil
        #expect(warmUp.title == "Deadlift · warm-up")
        #expect(state(restEndsAt: nil, next: warmUp).logTitle == "Log warm-up")
        var moved = ready
        moved.finished = "Deadlift done · top set 315 × 5"
        #expect(moved.eyebrow == "Deadlift done · top set 315 × 5")
    }

    @Test("the rest's length, the set that's up, and what the alert says")
    func restText() {
        let resting = state(restEndsAt: now)
        #expect(resting.restLength == "of 2:30")
        #expect(resting.upNow == "Set 2")
        #expect(resting.upNowLine == "Set 2 is up")
        #expect(deadlift.heading == "Deadlift, set 2 of 3")
        #expect(deadlift.alertBody == "Deadlift, set 2 of 3: 315 × 5.")
        #expect(deadlift.readyLine == "Target 3–5 reps @ 8 · Last time 305 × 5 · 5 · 4")
        var warmUp = deadlift
        warmUp.number = nil
        warmUp.target = nil
        warmUp.lastTime = nil
        #expect(state(restEndsAt: now, next: warmUp).upNow == "Warm-up")
        #expect(warmUp.readyLine == nil)
    }

    @Test("its content stays far under ActivityKit's 4 KB")
    func small() throws {
        let data = try JSONEncoder().encode(state(restEndsAt: now))
        #expect(data.count < 1024)
    }
}
