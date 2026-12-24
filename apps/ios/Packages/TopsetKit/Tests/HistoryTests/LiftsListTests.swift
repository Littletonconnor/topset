import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Lifts list")
struct LiftsListTests {
    let calendar = Calendar(identifier: .gregorian)
    var now: Date { DateComponents(calendar: calendar, year: 2026, month: 12, day: 12, hour: 18).date ?? .now }

    private func daysAgo(_ days: Int) -> Date {
        calendar.date(byAdding: .day, value: -days, to: now) ?? now
    }

    @Test("Recent holds the two weeks up to the latest lift")
    func recentWindow() {
        let ids = LiftsList.recentIDs([("squat", daysAgo(1)), ("bench", daysAgo(13)), ("row", daysAgo(20))])
        #expect(ids == ["squat", "bench"])
    }

    @Test("after a break, Recent still shows what was done last")
    func afterBreak() {
        let ids = LiftsList.recentIDs([("squat", daysAgo(40)), ("bench", daysAgo(45)), ("row", daysAgo(70))])
        #expect(ids == ["squat", "bench"])
        #expect(LiftsList.recentIDs([]).isEmpty)
    }

    @Test("cardio leaves the lift lists, and a search still finds it")
    func cardioLeavesLists() {
        let stats = [
            ExerciseStats(exerciseID: RunExercises.outdoor, name: "Outdoor Run", performedAt: now),
            ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: daysAgo(20)),
            ExerciseStats(exerciseID: RunExercises.walk, name: "Walk", performedAt: daysAgo(30)),
            ExerciseStats(exerciseID: "spin-bike", name: "Spin Bike", performedAt: daysAgo(3)),
            ExerciseStats(exerciseID: "barbell-row", name: "Barbell Row", performedAt: daysAgo(60)),
        ]
        let lists = LiftsList.lists(stats, search: "")
        #expect(lists.recent.map(\.exerciseID) == ["back-squat"])
        #expect(lists.all.map(\.exerciseID) == ["back-squat", "barbell-row"])
        #expect(LiftsList.lists(stats, search: "run").all.map(\.exerciseID) == [RunExercises.outdoor])
    }

    @Test("a search finds a lift by its words in any order and by its other names")
    func searchByOtherNames() {
        let stats = [
            ExerciseStats(exerciseID: "romanian-deadlift", name: "Romanian Deadlift", performedAt: now),
            ExerciseStats(exerciseID: "barbell-bench-press", name: "Barbell Bench Press", performedAt: now),
            ExerciseStats(exerciseID: "cx_1", name: "Garage Sled", performedAt: now),
        ]
        func found(_ search: String) -> [String] { LiftsList.lists(stats, search: search).all.map(\.exerciseID) }
        #expect(found("rdl") == ["romanian-deadlift"])
        #expect(found("press bench") == ["barbell-bench-press"])
        #expect(found("sled") == ["cx_1"])
        #expect(found("curl").isEmpty)
    }

    @Test("when every lift is recent, one list says it once")
    func oneList() {
        let stats = [
            ExerciseStats(exerciseID: "barbell-row", name: "Barbell Row", performedAt: now),
            ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: daysAgo(2)),
        ]
        let lists = LiftsList.lists(stats, search: "")
        #expect(lists.recent.isEmpty)
        #expect(!lists.titlesAll)
        #expect(lists.all.map(\.exerciseID) == ["back-squat", "barbell-row"])

        let walk = ExerciseStats(exerciseID: RunExercises.walk, name: "Walk", performedAt: now)
        let withWalk = LiftsList.lists(stats + [walk], search: "")
        #expect(withWalk.recent.isEmpty)
        #expect(withWalk.titlesAll)
    }

    @Test("a lift's figure is its number over what it measures, and nothing before there is one")
    func figure() {
        let stat = ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: now)
        #expect(LiftListRow.figure(stat, trend: nil) == nil)
        stat.bestE1RMLb = 332
        #expect(LiftListRow.figure(stat, trend: nil) == .init(value: "332 lb", caption: "Est. max"))
        var pullUps = LiftTrend(exerciseID: "pull-up", values: [8, 9], best: nil, scale: .short)
        pullUps.climb = .reps
        #expect(LiftListRow.figure(stat, trend: pullUps) == .init(value: "9", caption: "Most reps"))
    }

    @Test("the day reads Today, Yesterday, a weekday within the week, then a date")
    func dayText() {
        #expect(LiftListRow.day(now, now: now, calendar: calendar) == "Today")
        #expect(LiftListRow.day(daysAgo(1), now: now, calendar: calendar) == "Yesterday")
        #expect(
            LiftListRow.day(daysAgo(3), now: now, calendar: calendar)
                == daysAgo(3).formatted(.dateTime.weekday(.abbreviated)))
        #expect(
            LiftListRow.day(daysAgo(10), now: now, calendar: calendar)
                == daysAgo(10).formatted(.dateTime.month(.abbreviated).day()))
        #expect(
            LiftListRow.day(daysAgo(400), now: now, calendar: calendar)
                == daysAgo(400).formatted(.dateTime.month(.abbreviated).day().year()))
    }
}
