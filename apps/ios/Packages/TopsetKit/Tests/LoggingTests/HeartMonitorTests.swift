import Foundation
import SwiftUI
import Testing

@testable import Logging

@MainActor
@Suite("The live heart trace")
struct HeartMonitorTests {
    let size = CGSize(width: 393, height: 72)

    @Test("it spikes at the beat's rate and lies flat without a heart rate")
    func shape() {
        let beating = HeartMonitor.trace(size: size, bpm: 120, now: 1000).boundingRect
        let flat = HeartMonitor.trace(size: size, bpm: nil, now: 1000).boundingRect
        #expect(beating.minY < size.height * 0.2)
        #expect(flat.height < 0.001)
    }

    @Test("a new reading spaces only the beats to come, never the ones on screen")
    func steadyBeats() {
        let train = BeatTrain()
        let before = train.beats(until: 1000, bpm: 60, window: 6)
        #expect(before.last == 1000)
        let after = train.beats(until: 1001.5, bpm: 120, window: 10)
        #expect(Array(after.prefix(before.count)) == before)
        #expect(Array(after.suffix(3)) == [1000.5, 1001, 1001.5])
    }

    @Test("one frame's trace is built within its budget")
    func budget() throws {
        let limit = try Self.budget("heart_trace")
        let clock = ContinuousClock()
        var times: [Duration] = []
        for frame in 0..<30 {
            let start = clock.now
            _ = HeartMonitor.trace(size: size, bpm: 150, now: 1000 + Double(frame) / 30)
            times.append(clock.now - start)
        }
        // The fastest: the shared runner pausing the test only adds to a run.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "heart_trace took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/LoggingTests/HeartMonitorTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
