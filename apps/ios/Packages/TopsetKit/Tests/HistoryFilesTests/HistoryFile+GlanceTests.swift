import Foundation
import Testing

@testable import HistoryFiles

@Suite("What the share card says")
struct HistoryFileGlanceTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = HistoryFileTests.utc
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private func day(_ text: String) throws -> Date {
        try Date("\(text)T12:00:00Z", strategy: .iso8601)
    }

    private func glance(_ text: String) throws -> HistoryFile.Glance {
        try HistoryFile.read(text, timeZone: HistoryFileTests.utc).glance(now: day("2026-12-25"), calendar: calendar)
    }

    @Test("the workouts, the days, and the best recent set of the lifts done most")
    func ready() throws {
        let glance = try glance(
            """
            Date,Workout,Exercise,Weight (lbs),Reps
            2026-06-01,Push,Bench Press,315,5
            2026-11-03,Push,Bench Press,180,8
            2026-12-21,Push,Bench Press,185,8
            2026-12-21,Push,Bench Press,185,7
            2026-12-21,Push,Squat,245,7
            2026-12-21,Push,Squat,245,6
            2026-12-21,Push,Row,155,8
            2026-12-21,Push,Curl,35,10
            2026-12-21,Push,Curl,35,9
            2026-12-21,Push,Push-Up,,20
            """)
        #expect(glance.workouts == 3)
        #expect(glance.span == "Jun 1 to Dec 21")
        #expect(glance.lifts.map(\.name) == ["Bench Press", "Curl", "Squat"])
        #expect(glance.lifts.map(\.best) == ["185 lb × 8", "35 lb × 10", "245 lb × 7"])
    }

    @Test("a load shows in the file's own unit, or bare when the file doesn't say")
    func units() throws {
        let metric = try glance("Date,Exercise,Weight (kg),Reps\n2026-12-01,Squat,102.5,5")
        #expect(metric.lifts.first?.best == "102.5 kg × 5")
        #expect(metric.span == "Dec 1")
        let bare = try glance("Date,Exercise Name,Weight,Reps\n2026-12-01,Squat,100,5")
        #expect(bare.lifts.first?.best == "100 × 5")
    }

    @Test("years of history read as months")
    func years() throws {
        let span = HistoryFile.span(
            from: try day("2024-01-08"), to: try day("2026-12-11"), now: try day("2026-12-25"), calendar: calendar)
        #expect(span == "Jan 2024 to Dec 2026")
    }

    @Test("a file that holds no workouts says why, and one too large waits for Topset")
    func look() async throws {
        let folder = FileManager.default.temporaryDirectory
        let url = folder.appending(path: "look-\(UUID().uuidString).csv")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("a,b\n1,2\n".utf8).write(to: url)
        #expect(await HistoryFile.look(at: url) == .notWorkouts(.unknownFormat))
        try Data("Date,Exercise,Reps\n2026-12-01,Plank,\n".utf8).write(to: url)
        #expect(await HistoryFile.look(at: url) == .notWorkouts(.empty))
        try Data(repeating: 0x2C, count: HistoryFile.glanceBytes + 1).write(to: url)
        #expect(await HistoryFile.look(at: url) == .later)
    }
}
