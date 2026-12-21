import Foundation
import Testing

@testable import Store

@Suite("Stopwatch")
struct StopwatchTests {
    @Test("a duration reads in milliseconds")
    func milliseconds() {
        #expect(Stopwatch.milliseconds(.seconds(2)) == 2000)
        #expect(Stopwatch.milliseconds(.milliseconds(15)) == 15)
        #expect(Stopwatch.milliseconds(.microseconds(500)) == 0.5)
    }

    @Test("each lap counts from the one before, and the laps add up to the total")
    func laps() async throws {
        var watch = Stopwatch()
        try await Task.sleep(for: .milliseconds(20))
        let first = watch.lap()
        let second = watch.lap()
        #expect(first >= 20)
        // The second lap starts where the first ended, so it holds none of the sleep.
        #expect(second < first)
        #expect(watch.total >= first + second)
    }
}
