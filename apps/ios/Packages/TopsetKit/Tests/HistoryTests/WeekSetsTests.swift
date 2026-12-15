import Foundation
import Store
import Testing
import Training

@testable import History

@Suite("Week sets")
struct WeekSetsTests {
    /// A Monday, so day(0) to day(6) is one ISO week.
    let monday = Calendar.iso.date(from: DateComponents(year: 2026, month: 11, day: 2, hour: 12)) ?? .now
    func day(_ offset: Int) -> Date { monday.addingTimeInterval(Double(offset) * 86_400) }
    func set(_ load: Double, rpe: Double?, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: 5, rpe: rpe)
    }
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    @Test("hard sets each week, empty weeks kept, the average over every week")
    func weeks() {
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(45, rpe: nil, warmup: true), set(100, rpe: 8), set(100, rpe: 6)]),
                (id: "b", date: day(2), sets: [set(100, rpe: nil)]),
                (id: "c", date: day(14), sets: [set(105, rpe: 9), set(105, rpe: 9)]),
            ], traits: traits)
        let sets = WeekSets(history.sessions, since: day(-1), now: day(15))
        #expect(sets.weeks.map(\.sets) == [2, 0, 2])
        #expect(sets.weeks[0].days.count == 2)
        #expect(abs(sets.average - 4.0 / 3) < 0.001)
        #expect(sets.thisWeek == 2)
        #expect(sets.effort.map(\.sets) == [0, 1, 2, 0])
        #expect(sets.unrated == 1)
    }

    @Test("sets read to one decimal")
    func text() {
        #expect(WeekSets.setsText(2.6666) == "2.7")
        #expect(WeekSets.setsText(3) == "3")
    }

    @Test("best reps at each weight, heaviest first")
    func weights() {
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [SetInput(type: .working, loadLb: 95, reps: 8, rpe: 8)]),
                (id: "b", date: day(7), sets: [SetInput(type: .working, loadLb: 100, reps: 6, rpe: 8)]),
                (id: "c", date: day(9), sets: [SetInput(type: .working, loadLb: 95, reps: 7, rpe: 8)]),
            ], traits: traits)
        let rows = WeightRow.rows(history.sessions)
        #expect(rows.map(\.loadLb) == [100, 95])
        #expect(rows.map(\.reps) == [6, 8])
    }
}
