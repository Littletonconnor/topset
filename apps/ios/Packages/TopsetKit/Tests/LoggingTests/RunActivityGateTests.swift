import Activities
import Foundation
import Testing

@testable import Logging

@Suite("Run activity updates")
struct RunActivityGateTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func state(_ distance: String, pausedAt: String? = nil) -> RunActivityAttributes.ContentState {
        .init(clockStart: start, pausedAt: pausedAt, distance: distance, unit: "mi", pace: nil, bpm: nil)
    }

    @Test("figures move on every five seconds, a pause shows at once, and nothing new waits a minute")
    func paced() {
        var gate = RunActivityGate()
        var sent: [Double] = []
        let steps: [(Double, RunActivityAttributes.ContentState)] = [
            (0, state("0.00")), (1, state("0.01")), (4.9, state("0.02")), (5, state("0.03")), (20, state("0.03")),
            (21, state("0.03", pausedAt: "0:21")), (22, state("0.03")), (81, state("0.03")), (82, state("0.03")),
        ]
        for (second, state) in steps where gate.lets(state, at: start.addingTimeInterval(second)) {
            sent.append(second)
        }
        #expect(sent == [0, 5, 21, 22, 82])
    }
}
