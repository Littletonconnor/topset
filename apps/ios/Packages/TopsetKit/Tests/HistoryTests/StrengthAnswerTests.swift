import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Am I getting stronger")
struct StrengthAnswerTests {
    private let calendar: Calendar
    private let now: Date

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        self.calendar = calendar
        now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12)))
    }

    /// A lift's sessions by month and day, with its number at each.
    private func lift(_ id: String, _ sessions: [(month: Int, day: Int, value: Double)]) -> LiftTrend {
        var trend = LiftTrend(exerciseID: id, values: sessions.map(\.value), best: nil, scale: .short)
        trend.dates = sessions.map {
            calendar.date(from: DateComponents(year: 2026, month: $0.month, day: $0.day, hour: 9)) ?? .distantPast
        }
        return trend
    }

    @Test("compares the lifts done lately with the end of October, and names the one that moved most")
    func stronger() throws {
        let answer = try #require(
            StrengthAnswer(
                [
                    lift("back-squat", [(9, 1, 240), (10, 28, 260), (12, 15, 273)]),
                    lift("barbell-bench-press", [(10, 20, 200), (12, 16, 206)]),
                    lift("barbell-row", [(10, 20, 150), (12, 16, 150)]),
                    // Not trained since October, so it says nothing about now.
                    lift("deadlift", [(9, 1, 300), (10, 20, 340)]),
                ], now: now, calendar: calendar))
        #expect(answer.verdict == .stronger)
        #expect(answer.title == "Stronger than in October")
        #expect(answer.detail(name: "Back Squat") == "2 of 3 lifts up, Back Squat most, +13 lb est. max")
        #expect(answer.exerciseID == "back-squat")
    }

    @Test("someone who started last month is compared with then")
    func newer() throws {
        let answer = try #require(
            StrengthAnswer(
                [
                    lift("back-squat", [(11, 10, 135), (12, 15, 150)]),
                    lift("barbell-bench-press", [(11, 11, 95), (12, 16, 100)]),
                ], now: now, calendar: calendar))
        #expect(answer.title == "Stronger than in November")
    }

    @Test("a lighter spell says how it comes back, and small moves are level")
    func notStronger() throws {
        let lighter = try #require(
            StrengthAnswer(
                [
                    lift("back-squat", [(10, 28, 300), (12, 15, 285)]),
                    lift("barbell-bench-press", [(10, 20, 200), (12, 16, 195)]),
                ], now: now, calendar: calendar))
        #expect(lighter.title == "Lighter than in October")
        #expect(
            lighter.detail(name: "Back Squat")
                == "2 of 2 lifts down, Back Squat most, −15 lb est. max. Steady weeks bring it back.")
        let level = try #require(
            StrengthAnswer(
                [
                    lift("back-squat", [(10, 28, 300), (12, 15, 301)]),
                    lift("barbell-bench-press", [(10, 20, 200), (12, 16, 200)]),
                ], now: now, calendar: calendar))
        #expect(level.title == "Level with October")
        #expect(level.detail(name: "Back Squat") == "2 lifts holding steady")
    }

    @Test("one lift, or nothing before this month, says nothing")
    func tooEarly() {
        let one = [lift("back-squat", [(10, 28, 300), (12, 15, 310)])]
        #expect(StrengthAnswer(one, now: now, calendar: calendar) == nil)
        let new = [
            lift("back-squat", [(12, 1, 135), (12, 15, 150)]), lift("deadlift", [(12, 2, 185), (12, 16, 200)]),
        ]
        #expect(StrengthAnswer(new, now: now, calendar: calendar) == nil)
    }
}
