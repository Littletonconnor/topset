import Foundation
import Store
import Synchronization
import Testing

@testable import AppFeature

@MainActor
@Suite("ReturnWatch", .serialized)
struct ReturnWatchTests {
    private final class Notes: Sendable {
        let all = Mutex<[Diagnostics.Note]>([])
        var cameBack: [Diagnostics.Note] { all.withLock { $0.filter { $0.message == "came back" } } }
    }

    @Test("coming back is timed once, step by step, and a launch or a glance away is not")
    func steps() async throws {
        let notes = Notes()
        Diagnostics.install(
            .init(issue: { _ in }, note: { note in notes.all.withLock { $0.append(note) } }))
        defer { Diagnostics.install(nil) }
        let watch = ReturnWatch(center: NotificationCenter())

        watch.handled(tabs: 1, alert: 2, run: 3)
        watch.cameOnScreen()
        watch.becameActive()
        watch.handled(tabs: 1, alert: 2, run: 3)
        watch.handled(tabs: 1, alert: 2, run: 3)
        let deadline = ContinuousClock.now + .seconds(5)
        while notes.cameBack.isEmpty, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(5)) }

        #expect(notes.cameBack.count == 1)
        let measured = try #require(notes.cameBack.first?.attributes)
        #expect(measured["alert_ms"] == .double(2))
        #expect(measured["system_ms"] != nil)
        #expect(measured["screens_ms"] != nil)
        #expect(measured["drawn_ms"] != nil)
        #expect(measured["system_busy_ms"] != nil)
    }
}
