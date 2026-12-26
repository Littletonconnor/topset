import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("A day of runs and walks")
struct RunDayTests {
    private let mile = RunUnit.mi.metres
    private let words = RunningWords(unit: .mi)

    /// One that started `hour` hours into Monday, December 21; a negative hour is the day before.
    private func outing(hour: Double, miles: Double, seconds: Double?, walk: Bool = true) -> RunSummary {
        let start = (LocalDate.date(from: "2026-12-21") ?? .distantPast).addingTimeInterval(hour * 3600)
        return RunSummary(
            workoutID: "\(hour)", exerciseID: walk ? RunExercises.treadmillWalk : RunExercises.outdoor, name: "",
            localDate: LocalDate.string(for: start), startedAt: start, metres: miles * mile, seconds: seconds,
            detail: nil, source: nil)
    }

    @Test("two walks on one day are one row, newest first, with their time together")
    func totals() throws {
        let walks = [
            outing(hour: 8, miles: 0.5, seconds: 600), outing(hour: 17, miles: 0.6, seconds: 720),
            outing(hour: -9, miles: 0.7, seconds: 721),
        ]
        let days = RunDay.days(walks)
        #expect(days.map(\.id) == ["2026-12-21", "2026-12-20"])
        let day = try #require(days.first)
        #expect(day.seconds == 1320)
        #expect(day.outings.map(\.workoutID) == ["17.0", "8.0"])
        #expect(day.only == nil)
        #expect(words.what(day) == "2 walks")
        #expect(days.last?.only == walks[2])
    }

    @Test("a run and a walk are named one by one")
    func mixed() {
        let day = RunDay(
            id: "2026-12-21",
            outings: [
                outing(hour: 8, miles: 3, seconds: 1620, walk: false), outing(hour: 17, miles: 1, seconds: 1200),
            ])
        #expect(words.what(day) == "3 mi run and 1 mi walk")
        #expect(day.time == 2820)
    }

    @Test("one with no time leaves the day's exact time out, so the total never reads short")
    func untimed() {
        let day = RunDay(
            id: "2026-12-21",
            outings: [outing(hour: 8, miles: 1, seconds: 1200), outing(hour: 17, miles: 1, seconds: nil)])
        #expect(day.seconds == nil)
        #expect(day.time == 1200)
    }

    @Test("a day with one reads as that run or walk")
    func single() {
        let day = RunDay(id: "2026-12-21", outings: [outing(hour: 8, miles: 5, seconds: 2700, walk: false)])
        #expect(words.what(day) == "Outdoor run")
    }
}
