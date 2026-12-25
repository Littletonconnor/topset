import Foundation
import Testing
import Training

@testable import WatchSync

@Suite("The Watch's own log")
struct WristLogTests {
    private func state(
        _ workout: WorkoutCopy? = sampleWorkout(), received: Int = 0, sent: Double = 0
    ) -> PhoneState {
        var state = PhoneState(
            sentAt: noon.addingTimeInterval(sent), received: ["w": received], unit: .pounds, countsRepsLeft: false,
            gym: WeightUnit.pounds.standardGym)
        state.workout = workout
        return state
    }

    private func wrist(_ state: PhoneState) -> WristLog {
        var log = WristLog(watch: "w")
        log.take(state)
        return log
    }

    private func logSet(_ id: String, in log: inout WristLog, at seconds: Double = 0) throws {
        let row = try #require(log.workout?.row(id))
        let done = log.log(row, figure: row.figure, now: noon.addingTimeInterval(seconds))
        #expect(done)
    }

    @Test("sets logged out of reach stay, over an older copy from the phone")
    func keepsPending() throws {
        var log = wrist(state())
        try logSet("s1", in: &log)
        try logSet("s2", in: &log, at: 200)
        #expect(log.batch.commands.map(\.number) == [1, 2])
        // The phone has the first only.
        var copy = sampleWorkout()
        copy.blocks[0][1].loggedAt = noon
        log.take(state(copy, received: 1, sent: 5))
        #expect(log.batch.commands.map(\.number) == [2])
        #expect(log.workout?.next?.id == "s3")
        #expect(log.workout?.restEndsAt == noon.addingTimeInterval(380))
    }

    @Test("an older word from the phone, delivered late, changes nothing")
    func lateState() throws {
        var log = wrist(state(sent: 10))
        try logSet("s1", in: &log)
        let before = log
        log.take(state(nil, received: 1, sent: 5))
        #expect(log == before)
    }

    @Test("numbers carry on past what the phone already has")
    func numbers() throws {
        var log = wrist(state(received: 7))
        try logSet("s1", in: &log)
        #expect(log.batch.commands.map(\.number) == [8])
    }

    @Test("a set missing its weight is not logged")
    func incomplete() throws {
        var log = wrist(state())
        let row = try #require(log.workout?.row("s1"))
        let done = log.log(row, figure: SetInput(type: .working, loadLb: nil, reps: 5, rpe: nil))
        #expect(!done)
        #expect(log.pending.isEmpty)
    }

    @Test("rates and takes back the last set, and moves the rest")
    func changes() throws {
        var log = wrist(state())
        try logSet("s1", in: &log)
        log.rate(try #require(log.workout?.row("s1")), rpe: 9, now: noon)
        #expect(log.workout?.row("s1")?.figure.rpe == 9)
        log.extendRest(by: 15, now: noon)
        #expect(log.workout?.restEndsAt == noon.addingTimeInterval(195))
        log.extendRest(by: 15, now: noon.addingTimeInterval(600))
        #expect(log.workout?.restEndsAt == noon.addingTimeInterval(195))
        log.endRest(now: noon)
        #expect(log.workout?.restEndsAt == nil)
        log.undoLast(now: noon)
        #expect(log.workout?.next?.id == "w1")
        #expect(log.workout?.row("s1")?.figure.rpe == nil)
    }

    @Test("a finished workout stays finished until the phone hears, and then takes its bests")
    func finishes() throws {
        var log = wrist(state())
        try logSet("s1", in: &log)
        log.finish(now: noon.addingTimeInterval(1800))
        #expect(log.workout == nil)
        #expect(log.summary?.sets == 1)
        #expect(log.summary?.seconds == 1800)
        log.take(state(received: 1, sent: 5))
        #expect(log.workout == nil)
        var done = state(nil, received: 2, sent: 9)
        done.finished = .init(workoutID: "ses", bests: ["Back squat"])
        log.take(done)
        #expect(log.pending.isEmpty)
        #expect(log.summary?.bests == ["Back squat"])
        log.add(.saved(healthID: nil), workoutID: "ses", now: noon)
        #expect(log.pending.count == 1)
    }

    @Test("a workout finished on the phone sums up here too; one thrown away just goes")
    func finishedOnPhone() throws {
        var log = wrist(state())
        try logSet("s1", in: &log)
        var thrownAway = log
        var done = state(nil, received: 1, sent: 9)
        done.finished = .init(workoutID: "ses", bests: [])
        log.take(done, now: noon.addingTimeInterval(900))
        #expect(log.summary?.seconds == 900)
        thrownAway.take(state(nil, received: 1, sent: 9))
        #expect(thrownAway.workout == nil)
        #expect(thrownAway.summary == nil)
    }

    @Test("reads back after the app was closed")
    func survives() throws {
        var log = wrist(state())
        try logSet("s1", in: &log)
        #expect(try JSONDecoder().decode(WristLog.self, from: JSONEncoder().encode(log)) == log)
    }
}
