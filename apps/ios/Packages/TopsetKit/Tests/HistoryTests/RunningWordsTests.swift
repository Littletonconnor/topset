import Testing
import Training

@testable import History

@Suite("Running words")
struct RunningWordsTests {
    private let words = RunningWords(unit: .mi)

    @Test("a week names only what it holds")
    func week() throws {
        let outings = [
            RunWeek.Outing(localDate: "2026-12-21", metres: 5000, seconds: 5000, isWalk: false),
            RunWeek.Outing(localDate: "2026-12-22", metres: 5000, seconds: 4240, isWalk: false),
            RunWeek.Outing(localDate: "2026-12-22", metres: 900, seconds: nil, isWalk: true),
        ]
        let week = try #require(RunWeek.last(1, of: outings, through: "2026-12-22").first)
        #expect(words.week(week) == "2 runs, 1 walk · 2 h 34 min")
        let walk = try #require(RunWeek.last(1, of: [outings[2]], through: "2026-12-22").first)
        #expect(words.week(walk) == "1 walk")
    }

    @Test("length reads in hours and minutes")
    func length() {
        #expect(words.length(49 * 60) == "49 min")
        #expect(words.length(3 * 3600) == "3 h")
        #expect(words.length(3599) == "1 h")
    }

    @Test("a row leaves out a time that was not logged")
    func detail() {
        #expect(
            words.detail(exerciseID: RunExercises.outdoor, seconds: 2987, pace: 553)
                == "Outdoor run · 49:47 · 9:13 /mi")
        #expect(words.detail(exerciseID: "incline-treadmill-walk", seconds: nil, pace: nil) == "Treadmill walk")
    }

    @Test("climb reads in feet beside miles and metres beside kilometres")
    func climb() {
        let feet = words.climb(30)
        #expect([feet.value, feet.unit] == ["98", "ft"])
        let metres = RunningWords(unit: .km).climb(30)
        #expect([metres.value, metres.unit] == ["30", "m"])
    }
}
