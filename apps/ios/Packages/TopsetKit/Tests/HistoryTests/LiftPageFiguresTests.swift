import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift page figures")
struct LiftPageFiguresTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double, _ reps: Int, rpe: Double? = 8) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe)
    }

    /// A sumo deadlift's first two weeks: a top set, then back-offs.
    var twoSessions: ExerciseHistory {
        ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(250, 5, rpe: 7), set(245, 5, rpe: 7), set(245, 5, rpe: 7)]),
                (id: "b", date: day(7), sets: [set(265, 7), set(225, 8), set(225, 8), set(225, 8)]),
            ], traits: traits)
    }

    @Test("no history: no last time, no records, no strength")
    func empty() {
        let figures = LiftPageFigures(ExerciseHistory(sessions: []), calibration: nil)
        #expect(figures.lastTime == nil)
        #expect(figures.records.isEmpty)
        #expect(figures.strength == .noEstimate)
    }

    @Test("one session: last time has nothing to compare, and strength is one estimate")
    func oneSession() {
        let one = ExerciseHistory([(id: "a", date: day(0), sets: [set(250, 5, rpe: 7)])], traits: traits)
        let figures = LiftPageFigures(one, calibration: nil)
        #expect(figures.lastTime?.change == nil)
        #expect(figures.records.map(\.reps) == [5])
        #expect(figures.records.first?.isNew == true)
        guard case .about = figures.strength else {
            Issue.record("one session of a known lift reads as one estimate")
            return
        }
    }

    @Test("last time is the latest session one line per weight, against the one before")
    func lastTime() {
        let figures = LiftPageFigures(twoSessions, calibration: nil)
        let last = figures.lastTime
        #expect(last?.line.groups.map(\.figures) == ["7", "8, 8, 8"])
        #expect(last?.line.rpe == "RPE 8, 8, 8, 8")
        #expect(last?.before == day(0))
        #expect(last?.change?.isUp == true)
    }

    @Test("a session of warm-ups alone is left out of the comparison and the line")
    func lightSession() {
        let press = ExerciseHistory(
            [
                (id: "warmups", date: day(0), sets: [set(40, 5, rpe: nil), set(45, 5, rpe: nil)]),
                (id: "real", date: day(4), sets: [set(115, 7, rpe: 9), set(100, 7), set(100, 7)]),
            ], traits: traits)
        let figures = LiftPageFigures(press, calibration: nil)
        #expect(figures.lastTime?.change == nil)
        #expect(figures.records.map(\.reps) == [7])
        guard case .about(let about) = figures.strength else {
            Issue.record("one real session reads as one estimate")
            return
        }
        #expect(about > 140)
    }

    @Test("records are the heaviest weight for each rep count, gold when set last time")
    func records() {
        let figures = LiftPageFigures(twoSessions, calibration: nil)
        // 265 × 7 beats 250 × 5 for five reps too, so five has no row of its own.
        #expect(figures.records.map(\.reps) == [7, 8])
        #expect(figures.records.map(\.loadLb) == [265, 225])
        #expect(figures.records.map(\.isNew) == [true, true])
    }

    @Test("strength is a likely range while Topset learns the lift, and a line from the third session")
    func strength() {
        let steps = twoSessions.steps(since: .distantPast)
        let settling = LiftPageFigures.Settling(e1rmLb: 326, spread: 0.0625)
        #expect(
            LiftPageFigures.strength(steps, settling: settling)
                == .range(aboutLb: 326, lowLb: 326 * 0.9375, highLb: 326 * 1.0625))
        #expect(LiftPageFigures.strength([], settling: settling) == .noEstimate)
        let three = ExerciseHistory(
            (0..<3).map { (id: "s\($0)", date: day($0 * 7), sets: [set(Double(250 + $0 * 5), 5)]) }, traits: traits)
        #expect(LiftPageFigures.strength(three.steps(since: .distantPast), settling: settling) == .line)
    }

    @Test("bodyweight reps give records nothing to show, and strength follows the most reps")
    func bodyweight() {
        let pullUps = ExerciseHistory(
            [(id: "a", date: day(0), sets: [SetInput(type: .working, loadLb: nil, reps: 8, rpe: 8)])],
            traits: ExerciseTraits(tracking: .reps, loadingType: .bodyweight, laterality: .bilateral))
        let figures = LiftPageFigures(pullUps, calibration: nil)
        #expect(figures.records.isEmpty)
        #expect(figures.strength == .climb(.reps))
        #expect(figures.lastTime?.line.groups.first?.load == "BW")
    }

    @Test("a planned set over the best for its reps reads as a record")
    func recordLine() {
        let records = LiftPageFigures(twoSessions, calibration: nil).records
        #expect(
            LiftPageFigures.recordLine(loadLb: 265, reps: 8, records: records)
                == "8 reps at 265 would be a new best. Your best for 8 is 225.")
        #expect(LiftPageFigures.recordLine(loadLb: 225, reps: 8, records: records) == nil)
        #expect(LiftPageFigures.recordLine(loadLb: 300, reps: 3, records: records) == nil)
    }

    @Test("the range reads in the lifter's unit with a next step")
    func rangeText() {
        #expect(LiftPageFigures.rangeText(lowLb: 306, highLb: 346) == "Likely 306 to 346 lb. It narrows as you log.")
    }
}
