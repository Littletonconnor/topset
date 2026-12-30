import Sentry
import Store
import Testing

@testable import AppFeature

@Suite("A slow moment's report")
struct CrashReportingStallsTests {
    private let issue = Diagnostics.Issue(
        area: "trophies", kind: "Slow: screen froze", code: nil, detail: "opening", ms: 332, isWarning: true)

    @Test("it carries what held the main thread, the most common first, and stays one Sentry issue")
    func threads() throws {
        let looks = Array(repeating: [0x1000, 0x2000], count: 3) + [[0x1000, 0x3000]] as [[UInt]]
        let event = CrashReporting.event(for: issue, looks: looks)
        let threads = try #require(event.threads)
        #expect(threads.map(\.name) == ["main thread, 75% of the wait", "main thread, 25% of the wait"])
        #expect(threads.map(\.current) == [true, false])
        #expect(
            threads.first?.stacktrace?.frames.map(\.instructionAddress) == ["0x0000000000001000", "0x0000000000002000"])
        #expect(event.fingerprint == CrashReporting.event(for: issue).fingerprint)
        #expect(event.extra?["looks"] as? Int == 4)
        #expect(event.extra?["ms"] as? Double == 332)
    }

    @Test("a wait with the main thread free says so")
    func free() {
        let event = CrashReporting.event(for: issue, looks: [])
        #expect(event.threads == nil)
        #expect(event.extra?["looks"] as? Int == 0)
    }
}
