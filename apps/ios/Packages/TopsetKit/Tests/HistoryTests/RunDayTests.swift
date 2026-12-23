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

    @Test("two walks on one day are one row with their distance, time and mile time together")
    func totals() throws {
        let walks = [
            outing(hour: 8, miles: 0.5, seconds: 600), outing(hour: 17, miles: 0.6, seconds: 720),
            outing(hour: -9, miles: 0.7, seconds: 721),
        ]
        let days = RunDay.days(walks, unit: .mi)
        #expect(days.map(\.id) == ["2026-12-21", "2026-12-20"])
        let day = try #require(days.first)
        #expect(abs(day.metres / mile - 1.1) < 0.001)
        #expect(day.outings.map(\.workoutID) == ["17.0", "8.0"])
        #expect(day.only == nil)
        #expect(words.day(day) == "2 walks · 22:00 · 20:00 /mi")
        #expect(days.last?.only == walks[2])
    }

    @Test("a run and a walk add up without a mile time, which they don't share")
    func mixed() {
        let day = RunDay(
            id: "2026-12-21",
            outings: [
                outing(hour: 8, miles: 3, seconds: 1620, walk: false), outing(hour: 17, miles: 1, seconds: 1200),
            ], unit: .mi)
        #expect(day.runMetres == 3 * mile)
        #expect(day.walkMetres == mile)
        #expect(day.pace == nil)
        #expect(words.day(day) == "1 run, 1 walk · 47:00")
    }

    @Test("one with no time leaves the day's time out, so the total never reads short")
    func untimed() {
        let day = RunDay(
            id: "2026-12-21",
            outings: [outing(hour: 8, miles: 1, seconds: 1200), outing(hour: 17, miles: 1, seconds: nil)], unit: .mi)
        #expect(day.seconds == nil)
        #expect(words.day(day) == "2 walks")
    }

    @Test("a day with one reads as that run or walk")
    func single() {
        let day = RunDay(
            id: "2026-12-21", outings: [outing(hour: 8, miles: 5, seconds: 2700, walk: false)], unit: .mi)
        #expect(words.day(day) == "Outdoor run · 45:00 · 9:00 /mi")
    }
}
