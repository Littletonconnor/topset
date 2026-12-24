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
    }

    @Test("a class goes by its own name, and one started before there were classes still reads")
    func names() throws {
        let spin = RunActivityAttributes(
            startedAt: now, walking: false, treadmill: false, exerciseID: "spin-bike", name: "Spin class")
        #expect(spin.title == "Spin class")
        let old = Data(#"{"startedAt":0,"walking":true,"treadmill":false}"#.utf8)
        #expect(try JSONDecoder().decode(RunActivityAttributes.self, from: old).title == "Outdoor walk")
    }

    @Test("the state stays far under ActivityKit's 4 KB")
    func size() throws {
        #expect(try JSONEncoder().encode(state()).count < 300)
    }
}
