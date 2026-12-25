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

    @Test("a week in time counts rides first, and names only what it holds")
    func cardioWeek() throws {
        func week(_ families: [CardioFamily]) throws -> String {
            let pieces = families.map { CardioWeek.Piece(localDate: "2026-12-21", seconds: 1800, family: $0) }
            return words.week(try #require(CardioWeek.last(1, of: pieces, through: "2026-12-22").first))
        }
        #expect(try week([.walk, .run, .ride, .ride]) == "2 rides, 1 run, 1 walk")
        #expect(try week([.ride, .other, .other]) == "1 ride, 2 other")
        #expect(try week([.other, .other]) == "2 sessions")
    }

    @Test("a kind goes by its name on the Cardio sheet, or the catalog's")
    func titles() {
        #expect(words.title("spin-bike") == "Spin class")
        #expect(words.title("open-water-swim") == "Open-Water Swim")
    }

    @Test("a row leaves out a time that was not logged")
    func detail() {
        #expect(
            words.detail(exerciseID: RunExercises.outdoor, seconds: 2987, pace: 553)
                == "Outdoor run · 49:47 · 9:13 /mi")
        #expect(words.detail(exerciseID: "incline-treadmill-walk", seconds: nil, pace: nil) == "Treadmill walk")
    }

    @Test("this week reads against last week, or by its time when there was none")
    func besideThisWeek() {
        let walk = RunWeek.Outing(localDate: "2026-12-24", metres: 1223, seconds: 850, isWalk: true)
        let before = RunWeek.Outing(localDate: "2026-12-20", metres: 1126.54, seconds: nil, isWalk: true)
        #expect(words.besideThisWeek(RunWeek.last(12, of: [walk], through: "2026-12-24")) == "14 min")
        let last = "Last week " + DistanceUnit.long.text(1126.54)
        #expect(words.besideThisWeek(RunWeek.last(12, of: [walk, before], through: "2026-12-24")) == last)
        #expect(words.besideThisWeek(RunWeek.last(12, of: [walk], through: "2027-01-02")).hasPrefix("Last week "))
    }
}
