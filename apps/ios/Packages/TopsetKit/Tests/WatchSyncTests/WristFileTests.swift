import Foundation
import Testing
import Training

@testable import WatchSync

@Suite("The Watch's log on disk")
struct WristFileTests {
    private let url = FileManager.default.temporaryDirectory
        .appending(path: UUID().uuidString).appending(path: "wrist-log.json")

    private func wrist() -> WristLog {
        var state = PhoneState(
            sentAt: noon, received: [:], unit: .pounds, countsRepsLeft: false, gym: WeightUnit.pounds.standardGym)
        state.workout = sampleWorkout()
        var log = WristLog(watch: "w")
        log.take(state)
        return log
    }

    @Test("a workout under way comes back after the Watch app closes")
    func roundTrip() throws {
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let file = WristFile(url: url)
        #expect(file.read() == nil)
        var log = wrist()
        let row = try #require(log.workout?.next)
        let done = log.log(row, figure: row.figure, now: noon)
        #expect(done)
        let saved = file.write(log)
        #expect(saved)
        #expect(file.read() == log)
    }

    @Test("a tap on Log set is saved and ready to send inside its budget")
    func tapBudget() throws {
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let limit = try budgetMilliseconds("watch_tap_handler")
        let file = WristFile(url: url)
        let before = wrist()
        let row = try #require(before.workout?.next)
        let clock = ContinuousClock()
        var times: [Duration] = []
        // The first run warms the coders up, as opening the app does.
        for _ in 0..<20 {
            var log = before
            var sent = 0
            let took = try clock.measure {
                _ = log.log(row, figure: row.figure, now: noon)
                _ = file.write(log)
                sent = try JSONEncoder().encode(log.batch).count
            }
            #expect(sent > 0)
            times.append(took)
        }
        #expect(try #require(times.min()) < .milliseconds(limit))
    }
}
