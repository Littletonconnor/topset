import Foundation
import Testing
import Training

@testable import Store

@Suite("Exercise progress")
struct ExerciseHistoryProgressTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double, _ reps: Int, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: nil)
    }

    /// 200 × 6 (240), 210 × 4 (238), 210 × 6 (252), then 4 weeks off, 210 × 5 (245).
    var history: ExerciseHistory {
        ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(135, 5, warmup: true), set(200, 6), set(200, 6)]),
                (id: "b", date: day(7), sets: [set(210, 4), set(210, 4), set(210, 4)]),
                (id: "c", date: day(14), sets: [set(210, 6), set(210, 5)]),
                (id: "d", date: day(42), sets: [set(210, 5), set(210, 5)]),
            ], traits: traits)
    }

    @Test("the best only steps up at a new best, and the first session is never a PR")
    func steps() {
        let steps = history.steps(since: day(0))
        #expect(steps.map(\.id) == ["a", "b", "c", "d"])
        #expect(steps.map(\.bestLb) == [240, 240, 252, 252])
        #expect(steps.map(\.isPR) == [false, false, true, false])
    }

    @Test("the strength line is the best of each session and the two before it")
    func trend() {
        let steps = history.steps(since: day(0))
        #expect(steps.map { $0.trendLb.rounded() } == [240, 240, 252, 252])
        // d (245) still reads 252: c is one of its last three.
        #expect(steps.last.map { $0.e1rmLb.rounded() } == 245)
        // The line names the session it comes from: each one's own until c, then c.
        #expect(steps.map(\.trendID) == ["a", "a", "c", "c"])
        #expect(steps.last?.trendDate == day(14))
    }

    @Test("a session of warm-ups alone stays a session but leaves the line")
    func light() {
        let warmUps = ExerciseHistory(
            [
                (id: "real", date: day(0), sets: [set(115, 7), set(100, 7)]),
                (id: "warmups", date: day(2), sets: [set(40, 5), set(45, 5)]),
                (id: "next", date: day(4), sets: [set(115, 8)]),
            ], traits: traits)
        #expect(warmUps.lightIDs == ["warmups"])
        #expect(warmUps.steps(since: day(0)).map(\.id) == ["real", "next"])
        #expect(warmUps.sessions.count == 3)
        // A heavier day after a light start is progress, not a light session.
        let climb = ExerciseHistory(
            [(id: "a", date: day(0), sets: [set(135, 5)]), (id: "b", date: day(7), sets: [set(185, 5)])],
            traits: traits)
        #expect(climb.lightIDs.isEmpty)
        // A long climb, 100 to 200 lb, keeps its early sessions on the line.
        let months = ExerciseHistory(
            (0..<11).map { week in (id: "w\(week)", date: day(week * 7), sets: [set(100 + Double(week) * 10, 5)]) },
            traits: traits)
        #expect(months.lightIDs.isEmpty)
        #expect(months.steps(since: day(0)).count == 11)
        #expect(ExerciseHistory([(id: "one", date: day(0), sets: [set(45, 5)])], traits: traits).lightIDs.isEmpty)
    }

    @Test("a window that opens mid-climb keeps the real best")
    func window() {
        let steps = history.steps(since: day(10))
        #expect(steps.map(\.id) == ["c", "d"])
        #expect(steps.first?.isPR == true)
        #expect(steps.last?.bestLb == 252)
    }

    @Test("work is the heaviest working load and each working set's reps, warm-ups aside")
    func work() {
        let work = history.work(since: day(0))
        #expect(work.map(\.topLoadLb) == [200, 210, 210, 210])
        #expect(work.first?.reps == [6, 6])
        #expect(work.map(\.totalReps) == [12, 12, 11, 10])
    }

    @Test("three weeks or more between sessions is time off")
    func gaps() {
        let gaps = ExerciseHistory.gaps(history.steps(since: day(0)).map(\.date))
        #expect(gaps == [ExerciseHistory.Gap(start: day(14), end: day(42))])
        #expect(ExerciseHistory.gaps([day(0), day(20)]).isEmpty)
    }

    @Test("figures for a window come from one pass each, and a long history stays quick")
    func figures() {
        let figures = ExerciseHistory.Figures(history, since: day(10))
        #expect(figures.steps.map(\.id) == ["c", "d"])
        #expect(figures.work.count == 2)
        #expect(figures.bestLb == 252)
        let lowest = figures.steps.map(\.e1rmLb).min()
        #expect(figures.lowLb == lowest)
        #expect(figures.bestSets.count == 2)
        // A window that opens after the session holding its line up still has that set.
        #expect(ExerciseHistory.Figures(history, since: day(40)).bestSets.keys.sorted() == ["c", "d"])
        #expect(!figures.isLong)

        // Ten years of twice-weekly sessions, four sets each.
        let long = ExerciseHistory(
            (0..<1_040).map { index in
                let sets = (0..<4).map { _ in set(Double(135 + index % 120), 5) }
                return (id: "w\(index)", date: day(index * 3), sets: sets)
            }, traits: traits)
        let clock = ContinuousClock()
        let elapsed = clock.measure { _ = ExerciseHistory.Figures(long, since: day(0)) }
        #expect(elapsed < .milliseconds(100))
    }
}
