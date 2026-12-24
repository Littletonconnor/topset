import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Exercise screen")
struct ExerciseScreenTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func single(_ load: Double) -> SetInput { SetInput(type: .working, loadLb: load, reps: 1, rpe: nil) }

    @Test("since names the year only for a date before this year")
    func sinceYear() {
        let now = day(0)
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        #expect(ExerciseScreen.since(now, now: now) == "since \(now.formatted(.dateTime.month(.abbreviated).day()))")
        #expect(
            ExerciseScreen.since(lastYear, now: now)
                == "since \(lastYear.formatted(.dateTime.month(.abbreviated).day().year()))")
    }

    @Test("the chart card says how far the estimate moved, in green only when it went up")
    func change() {
        let since = String(ExerciseScreen.since(day(0)).dropFirst("since ".count))
        #expect(ExerciseScreen.change(20, since: day(0)) == .change("20 lb", up: true, since: "since \(since)"))
        #expect(ExerciseScreen.change(-5, since: day(0)) == .change("5 lb lower", up: false, since: "since \(since)"))
        #expect(ExerciseScreen.change(0.2, since: day(0)) == .note("Flat since \(since)"))
        // 10 lb on a 300 lb estimate is a normal day's swing.
        #expect(ExerciseScreen.change(10, since: day(0), of: 300) == .note("Flat since \(since)"))
        #expect(
            ExerciseScreen.change(15, since: day(0), of: 300) == .change("15 lb", up: true, since: "since \(since)"))
        // Unless the bar itself got heavier, which is no swing.
        #expect(
            ExerciseScreen.change(10, since: day(0), of: 400, topSetLb: 15)
                == .change("15 lb on your top set", up: true, since: "since \(since)"))
        #expect(ExerciseScreen.change(10, since: day(0), of: 400, topSetLb: 0) == .note("Flat since \(since)"))
    }

    @Test("back after three weeks off under the best, the card says the best still stands")
    func backAfterBreak() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let back = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [single(264)]),
                (id: "b", date: day(7), sets: [single(260)]),
                (id: "c", date: day(35), sets: [single(250)]),
            ], traits: traits)
        let date = day(0).formatted(.dateTime.month(.abbreviated).day())
        #expect(ExerciseScreen.backAfterBreak(back) == "Your best is still 264 lb, from \(date).")
        let steady = ExerciseHistory(
            [(id: "a", date: day(0), sets: [single(264)]), (id: "b", date: day(7), sets: [single(250)])],
            traits: traits)
        #expect(ExerciseScreen.backAfterBreak(steady) == nil)
    }

    @Test("a touched point names the set its number comes from, and why an older one when it is")
    func pointNote() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let history = ExerciseHistory(
            [(id: "a", date: day(0), sets: [single(280)]), (id: "b", date: day(7), sets: [single(250)])],
            traits: traits)
        let steps = history.steps(since: day(0))
        #expect(ExerciseScreen.pointNote(steps[0], set: "280 × 1") == "From your best set that day, 280 × 1.")
        let date = day(0).formatted(.dateTime.month(.abbreviated).day())
        let why = "The line keeps your best of 3 workouts, so one off day won't drop it."
        #expect(ExerciseScreen.pointNote(steps[1], set: "280 × 1") == "From your \(date) set, 280 × 1. \(why)")
    }

    @Test("a lift with no estimate says how its reps or its heaviest set moved")
    func climbDetail() {
        func points(_ values: [Double]) -> [TrendChart.Point] {
            values.enumerated().map {
                TrendChart.Point(id: "\($0.offset)", date: day($0.offset * 7), value: $0.element)
            }
        }
        let since = ExerciseScreen.since(day(0))
        #expect(
            ExerciseScreen.climbDetail(points([360, 370]), kind: .topSet) == .change("10 lb", up: true, since: since))
        #expect(
            ExerciseScreen.climbDetail(points([9, 8]), kind: .reps) == .change("1 rep lower", up: false, since: since))
        #expect(ExerciseScreen.climbDetail(points([9, 9]), kind: .reps) == .note("Flat \(since)"))
    }

    @Test("only the ranges shorter than a lift's history are offered, then All")
    func ranges() {
        #expect(ExerciseScreen.Period.available(since: nil, now: day(0)).isEmpty)
        #expect(ExerciseScreen.Period.available(since: day(-14), now: day(0)).isEmpty)
        #expect(
            ExerciseScreen.Period.available(since: day(-120), now: day(0)) == [.oneMonth, .threeMonths, .all])
        #expect(ExerciseScreen.Period.available(since: day(-800), now: day(0)) == ExerciseScreen.Period.allCases)
    }
}
