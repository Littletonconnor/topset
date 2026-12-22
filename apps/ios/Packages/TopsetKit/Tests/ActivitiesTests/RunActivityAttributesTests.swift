import Foundation
import Testing

@testable import Activities

@Suite("Run activity")
struct RunActivityAttributesTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    private func state(pausedAt: String? = nil, unit: String = "mi") -> RunActivityAttributes.ContentState {
        .init(clockStart: now, pausedAt: pausedAt, distance: "2.41", unit: unit, pace: "8:52", bpm: 148)
    }

    @Test("running figures go out of date after three minutes; paused ones don't")
    func staleDate() {
        #expect(state().staleDate(at: now) == now.addingTimeInterval(180))
        #expect(state(pausedAt: "24:10").staleDate(at: now) == nil)
    }

    @Test("it names the kind of run or walk and its unit")
    func words() {
        #expect(RunActivityAttributes(startedAt: now, walking: true, treadmill: true).title == "Treadmill walk")
        #expect(RunActivityAttributes(startedAt: now, walking: false, treadmill: false).title == "Outdoor run")
        #expect(state().paceLabel == "Mile time")
        #expect(state(unit: "km").paceLabel == "Km time")
    }

    @Test("the state stays far under ActivityKit's 4 KB")
    func size() throws {
        #expect(try JSONEncoder().encode(state()).count < 300)
    }
}
