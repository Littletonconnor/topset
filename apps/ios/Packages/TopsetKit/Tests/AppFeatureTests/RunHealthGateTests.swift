import Store
import Testing

@testable import AppFeature

@MainActor
@Suite("RunHealthGate")
struct RunHealthGateTests {
    @Test("a lifter Health has nothing to ask: the gate is open, so Start opens the run on the tap")
    func answered() async {
        let asked = Counter()
        let gate = RunHealthGate(permissions: permissions(needsAsking: false, asked: asked))
        await gate.check()
        #expect(!gate.needsAsking)
        #expect(asked.taps == 0)
    }

    @Test("a lifter Health still has to ask sees its sheet once, then the gate is open")
    func unasked() async {
        let asked = Counter()
        let gate = RunHealthGate(permissions: permissions(needsAsking: true, asked: asked))
        await gate.check()
        #expect(gate.needsAsking)
        await gate.ask()
        #expect(asked.taps == 1)
        #expect(!gate.needsAsking)
    }

    @Test("before the check comes back the gate is open, so Start never waits on Health")
    func unchecked() {
        let gate = RunHealthGate(permissions: permissions(needsAsking: true, asked: Counter()))
        #expect(!gate.needsAsking)
    }

    private func permissions(needsAsking: Bool, asked: Counter) -> SystemPermissions {
        SystemPermissions(
            requestHealth: { asked.taps += 1 }, requestNotifications: { false }, notificationsAllowed: { false },
            healthNeedsAsking: { needsAsking })
    }
}

@MainActor
private final class Counter {
    var taps = 0
}
