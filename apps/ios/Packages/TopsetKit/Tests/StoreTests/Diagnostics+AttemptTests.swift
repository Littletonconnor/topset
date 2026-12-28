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
}
