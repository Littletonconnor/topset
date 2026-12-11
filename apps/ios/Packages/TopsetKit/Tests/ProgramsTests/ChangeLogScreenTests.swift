import Foundation
import Testing

@testable import Programs

@MainActor
@Suite("Change log")
struct ChangeLogScreenTests {
    @Test("lines from every source come out newest first, one section per day")
    func groups() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        func line(_ id: String, _ iso: String) throws -> LogLine {
            let at = try Date(iso, strategy: .iso8601)
            return LogLine(id: id, at: at, title: id, detail: "", state: .plain)
        }
        let days = LogDay.group(
            [
                try line("workout", "2026-12-09T23:00:00Z"),
                try line("change", "2026-12-10T15:00:00Z"),
                try line("draft", "2026-12-10T18:00:00Z"),
            ],
            calendar: calendar)
        #expect(days.map { $0.lines.map(\.id) } == [["draft", "change"], ["workout"]])
    }
}
