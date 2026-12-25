import Foundation
import Testing
import Training

@testable import WatchSync

@Suite("What the Watch sends")
struct WatchCommandTests {
    private func command(_ number: Int) -> WatchCommand {
        WatchCommand(number: number, workoutID: "ses", madeAt: noon, action: .skip(liftID: "squat"))
    }

    @Test("a batch gives only what the phone still needs, in order")
    func afterNumber() {
        let batch = WatchBatch(watch: "w", commands: [command(3), command(1), command(2)])
        #expect(batch.commands(after: 1).map(\.number) == [2, 3])
        #expect(batch.commands(after: 3).isEmpty)
    }

    @Test("a Start delivered long after the tap starts nothing")
    func staleStart() {
        let batch = WatchBatch(watch: "w", commands: [], startedAt: noon)
        #expect(batch.asksToStart(now: noon.addingTimeInterval(2)))
        #expect(!batch.asksToStart(now: noon.addingTimeInterval(3600)))
        #expect(!WatchBatch(watch: "w", commands: []).asksToStart(now: noon))
    }

    @Test("every action reads back as it was sent")
    func roundTrip() throws {
        let figure = SetInput(type: .working, loadLb: 225, reps: 5, rpe: 8)
        let actions: [WatchCommand.Action] = [
            .set(.init(setID: "s1", liftID: "squat", figure: figure, loggedAt: noon)),
            .addSet(liftID: "squat", setID: "s4"),
            .skip(liftID: "squat"), .rest(endsAt: noon, seconds: 90), .rest(endsAt: nil, seconds: 0), .finish,
            .recording, .saved(healthID: UUID()), .saved(healthID: nil), .trouble(.saveHealth),
        ]
        let batch = WatchBatch(
            watch: "w",
            commands: actions.enumerated().map {
                WatchCommand(number: $0.offset + 1, workoutID: "ses", madeAt: noon, action: $0.element)
            })
        let data = try JSONEncoder().encode(batch)
        #expect(try JSONDecoder().decode(WatchBatch.self, from: data) == batch)
    }
}
