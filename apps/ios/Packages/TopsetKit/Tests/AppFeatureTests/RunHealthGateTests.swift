import Store
import Testing

@testable import AppFeature

@MainActor
@Suite("RunHealthGate")
struct RunHealthGateTests {
    @Test("a lifter Health has nothing to ask starts the run on the tap, without Health's sheet")
    func answered() async {
        let asked = Counter()
        let gate = RunHealthGate(permissions: permissions(needsAsking: false, asked: asked))
        await gate.check()
        var opened = false
        gate.start { opened = true }
        #expect(opened)
        #expect(asked.count == 0)
    }

    @Test("a lifter Health still has to ask sees its sheet first, then the run")
    func unasked() async {
        let asked = Counter()
        let gate = RunHealthGate(permissions: permissions(needsAsking: true, asked: asked))
        await gate.check()
        let opened = await withCheckedContinuation { continuation in
            gate.start { continuation.resume(returning: asked.count) }
        }
        #expect(opened == 1)
        #expect(!gate.needsAsking)
    }

    private func permissions(needsAsking: Bool, asked: Counter) -> SystemPermissions {
        SystemPermissions(
            requestHealth: { asked.count += 1 }, requestNotifications: { false }, notificationsAllowed: { false },
            healthNeedsAsking: { needsAsking })
    }
}

@MainActor
private final class Counter {
    var count = 0
}
