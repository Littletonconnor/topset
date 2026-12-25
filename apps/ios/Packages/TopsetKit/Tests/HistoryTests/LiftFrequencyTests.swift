import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift frequency: how often a lift is done")
struct LiftFrequencyTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    /// Friday, Jan 15, 2027.
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func day(_ daysAgo: Int) -> Date { now.addingTimeInterval(-Double(daysAgo) * 86_400) }

    func frequency(_ days: [Int], since start: Date = .distantPast) -> LiftFrequency {
        let history = ExerciseHistory(
            days.map {
                (id: "s\($0)", date: day($0), sets: [SetInput(type: .working, loadLb: 200, reps: 5, rpe: 8)])
            }, traits: traits)
        return LiftFrequency(history, since: start, now: now)
    }

    var weekday: String {
        LiftFrequency.weekdays[Calendar.iso.component(.weekday, from: now) - 1]
    }

    @Test("one workout reads as one, with its day")
    func one() {
        let one = frequency([0])
        #expect(one.value == "1")
        #expect(one.unit == "workout")
        #expect(one.detail == now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
    }

    @Test("two weeks in, it counts workouts and names the day they share")
    func two() {
        let two = frequency([7, 0])
        #expect(two.value == "2")
        #expect(two.unit == "workouts")
        #expect(!two.countsWeeks)
        #expect(two.detail == "Both on a \(weekday)")
        #expect(frequency([2, 0]).detail == "In one week")
        #expect(frequency([8, 7, 0]).detail == "In 2 weeks")
    }

    @Test("from the third week it counts weeks, and names the day when it never changed")
    func weeks() {
        let weekly = frequency([28, 21, 14, 7, 0])
        #expect(weekly.value == "5")
        #expect(weekly.unit == "of 5 weeks")
        #expect(weekly.countsWeeks)
        #expect(weekly.detail == "Every \(weekday)")
        let missed = frequency([28, 21, 7, 0])
        #expect(missed.value == "4")
        #expect(missed.unit == "of 5 weeks")
        #expect(missed.detail == "4 workouts")
    }

    @Test("this week counts only once the lift is done in it")
    func thisWeek() {
        #expect(frequency([28, 21, 14, 7]).unit == "of 4 weeks")
    }

    @Test("a range counts its own weeks, never the ones before the first workout")
    func range() {
        let long = Array(stride(from: 350, through: 0, by: -7))
        let quarter = frequency(long, since: day(90))
        #expect(quarter.detail == "Every \(weekday)")
        #expect(quarter.value == "13")
        #expect(frequency([21, 14, 7, 0], since: day(90)).unit == "of 4 weeks")
    }
}
