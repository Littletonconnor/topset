import Foundation
import Synchronization
import Testing

@testable import Store

// Part of the suite above it, because its tests share the one process-wide sink and run in turn.
extension DiagnosticsTests {
    @Test("attempt gives the value, or nil and an issue under the calling file's area")
    func attempt() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        let numbers = Data("[1,2]".utf8)
        #expect(Diagnostics.attempt { try JSONDecoder().decode([Int].self, from: numbers) } == [1, 2])
        #expect(Diagnostics.attempt { try JSONDecoder().decode([String].self, from: numbers) } == nil)

        // Other suites sync at the same time, and their unreadable answers land here too.
        let issues = received.issues.withLock { $0.filter { $0.area == "diagnostics.attempt-tests" } }
        #expect(issues.map(\.kind) == ["DecodingError"])
    }

    @Test("a file's area is its component, then what the extension does")
    func areas() {
        #expect(Diagnostics.area(ofFile: "Store/ProgramBook+Ramp.swift") == "program-book.ramp")
        #expect(Diagnostics.area(ofFile: "Store/Outbox.swift") == "outbox")
    }

    @Test("what ran past its budget is a warning once per launch; every run is timed")
    func timing() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for ms in [20.0, 80, 90] {
            Diagnostics.timing("test timed", area: "timing-test", Wait(ms: ms, budget: 50))
        }

        let issues = received.issues.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(issues == [.init(area: "timing-test", kind: "Slow: test timed", code: nil, isWarning: true)])
        let notes = received.notes.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(notes.map { $0.attributes["ms"] } == [.double(20), .double(80), .double(90)])
    }

    @Test("a slow wait names its longest step, once per launch whichever step it is")
    func slowStep() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for save in [70.0, 5] {
            Diagnostics.timing(
                "steps timed", area: "steps-test", Wait(ms: 80, budget: 50, steps: ["write": 10, "save": save]))
        }

        let issues = received.issues.withLock { $0.filter { $0.area == "steps-test" } }
        #expect(issues.map(\.detail) == ["save"])
        let notes = received.notes.withLock { $0.filter { $0.area == "steps-test" } }
        #expect(notes.map { $0.attributes["save_ms"] } == [.double(70), .double(5)])
        #expect(notes.first?.attributes["write_ms"] == .double(10))
    }
}
