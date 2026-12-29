import Foundation
import SwiftUI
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
        let lists = LiftsList.lists(stats)
        #expect(lists.recent.map(\.exerciseID) == ["back-squat"])
        // In one list or the other, never both.
        #expect(lists.all.map(\.exerciseID) == ["barbell-row"])
        #expect(lists.restTitle == "Other lifts")
        #expect(LiftsList.matches(stats, search: "run").map(\.exerciseID) == [RunExercises.outdoor])
    }

    @Test("a search finds a lift by its words in any order and by its other names")
    func searchByOtherNames() {
        let stats = [
            ExerciseStats(exerciseID: "romanian-deadlift", name: "Romanian Deadlift", performedAt: now),
            ExerciseStats(exerciseID: "barbell-bench-press", name: "Barbell Bench Press", performedAt: now),
            ExerciseStats(exerciseID: "cx_1", name: "Garage Sled", performedAt: now),
        ]
        func found(_ search: String) -> [String] { LiftsList.matches(stats, search: search).map(\.exerciseID) }
        #expect(found("rdl") == ["romanian-deadlift"])
        #expect(found("press bench") == ["barbell-bench-press"])
        #expect(found("sled") == ["cx_1"])
        #expect(found("curl").isEmpty)
        // Before anything is typed, everything is there to scroll.
        #expect(found("") == ["barbell-bench-press", "cx_1", "romanian-deadlift"])
    }

    @Test("when every lift is recent, one list says it once")
    func oneList() {
        let stats = [
            ExerciseStats(exerciseID: "barbell-row", name: "Barbell Row", performedAt: now),
            ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: daysAgo(2)),
        ]
        let lists = LiftsList.lists(stats)
        #expect(lists.recent.isEmpty)
        #expect(lists.restTitle == nil)
        #expect(lists.all.map(\.exerciseID) == ["back-squat", "barbell-row"])

        let walk = ExerciseStats(exerciseID: RunExercises.walk, name: "Walk", performedAt: now)
        let withWalk = LiftsList.lists(stats + [walk])
        #expect(withWalk.recent.isEmpty)
        #expect(withWalk.restTitle == "All lifts")
    }

    private func number(_ days: [(ago: Int, load: Double?, reps: Int)], bodyweight: Bool = false) -> LiftNumber {
        let traits = ExerciseTraits(
            tracking: bodyweight ? .reps : .weightReps, loadingType: bodyweight ? .bodyweight : .barbell,
            laterality: .bilateral)
        return LiftNumber(
            ExerciseHistory(
                days.map { day in
                    let set = SetInput(type: .working, loadLb: day.load, reps: day.reps, rpe: nil)
                    return (id: "\(day.ago)", date: daysAgo(day.ago), sets: [set])
                }, traits: traits), bodyweight: bodyweight)
    }

    @Test("a lift's figure is the number its page leads with: the weight lifted, or the most reps")
    func figure() {
        let stat = ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: now)
        // The best of the last three workouts, so an easy day never reads as lost strength.
        let squat = number([(14, 215, 5), (7, 225, 5), (0, 205, 8)])
        #expect(LiftListRow.figure(stat, number: squat) == .init(value: "225 lb", caption: nil))
        let pullUps = number([(7, nil, 8), (0, nil, 9)], bodyweight: true)
        #expect(LiftListRow.figure(stat, number: pullUps) == .init(value: "9 reps", caption: nil))
    }

    @Test("a lift left alone for six months shows its best set, and nothing before there is one")
    func oldFigure() {
        let stat = ExerciseStats(exerciseID: "back-squat", name: "Back Squat", performedAt: now)
        #expect(LiftListRow.figure(stat, number: nil) == nil)
        stat.bestE1RMLb = 332
        #expect(LiftListRow.figure(stat, number: nil) == .init(value: "332 lb", caption: "Est. max"))
        stat.bestSetLoadLb = 275
        stat.bestSetReps = 5
        #expect(LiftListRow.figure(stat, number: nil)?.caption == "Best set")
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
