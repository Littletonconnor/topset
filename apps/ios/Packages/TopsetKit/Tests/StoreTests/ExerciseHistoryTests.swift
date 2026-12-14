import Foundation
import Testing
import Training

@testable import Store

@Suite("Exercise history")
struct ExerciseHistoryTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double, _ reps: Int, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    var history: ExerciseHistory {
        ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(95, 5, warmup: true), set(180, 10, rpe: 9), set(180, 9, rpe: 9)]),
                (id: "b", date: day(7), sets: [set(185, 7, rpe: 9), set(185, 7, rpe: 9)]),
                (id: "c", date: day(14), sets: [set(185, 8, rpe: 8), set(185, 8, rpe: 8), set(185, 8, rpe: 8)]),
            ], traits: traits)
    }

    @Test("sessions are newest first, with the best set and its estimate")
    func sessions() {
        let latest = history.latest
        #expect(latest?.id == "c")
        // 185 × (8 + 2 RIR) / 30 → 246.67 → 247.
        #expect(latest?.e1rmLb == 247)
        #expect(latest?.bestSetText == "185 × 8 @ 8")
        #expect(latest?.text == "185 × 8, 8, 8 @ 8")
    }

    @Test("points run oldest first inside the window, and change is last minus first")
    func points() {
        #expect(history.points(.topSet, since: day(0)).map(\.value) == [180, 185, 185])
        #expect(history.points(.e1rm, since: day(7)).count == 2)
        #expect(history.change(.topSet, since: day(0)) == 5)
        #expect(history.change(.topSet, since: day(14)) == nil)
    }

    @Test("records list 1 to 10 reps; a heavier set for more reps stands for fewer")
    func records() {
        let rows = history.records()
        // Done: 10, 9 at 180; 7, 8 at 185. 185 × 7 stands for 1 to 7, the closest count to each.
        #expect(rows.map(\.reps) == Array(1...10))
        #expect(rows.map { $0.best?.loadLb } == [185, 185, 185, 185, 185, 185, 185, 185, 180, 180])
        #expect(rows[6].best?.reps == 7)
        #expect(rows[8].best?.reps == 9)
        #expect(rows[7].isExact)
        #expect(rows[0].isExact == false)
        // From the latest estimate, 247: 247 × 30 / 38 → 195.
        #expect(rows[7].estimateLb == 195)
    }

    @Test("warm-ups are never records")
    func warmUpsAreNotRecords() {
        let today = ExerciseHistory(
            [(id: "a", date: day(0), sets: [set(300, 1, warmup: true), set(250, 4)])],
            traits: traits)
        #expect(today.records()[0].best?.loadLb == 250)
    }

    @Test("sessions on the same day are marked so their rows show the time")
    func sharedDays() {
        let today = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(250, 4)]),
                (id: "b", date: day(0).addingTimeInterval(60), sets: [set(240, 4)]),
                (id: "c", date: day(7), sets: [set(240, 4)]),
            ], traits: traits)
        #expect(today.sharedDayIDs == ["a", "b"])
    }

    @Test("a hold charts its longest hold, not an estimate")
    func measured() {
        let hold = ExerciseTraits(tracking: .time, loadingType: .bodyweight, laterality: .bilateral)
        func plank(_ seconds: Double) -> SetInput {
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: seconds)
        }
        let planks = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [plank(40), plank(45)]),
                (id: "b", date: day(7), sets: [plank(60), plank(50)]),
            ], traits: hold)
        #expect(planks.points(.measure, since: day(0)).map(\.value) == [45, 60])
        #expect(planks.sessions.first?.e1rmLb == nil)
        #expect(history.sessions.first?.measure == nil)
        let figures = ExerciseHistory.Figures(planks, since: day(0))
        #expect(figures.measurePoints.map(\.value) == [45, 60])
        #expect(figures.measureChange?.hasPrefix("+0:15 since ") == true)
        #expect(planks.bestPace == nil)
    }

    @Test("cardio works out its best pace once, on load")
    func bestPace() {
        let cardio = ExerciseTraits(tracking: .distanceTime, loadingType: .time, laterality: .bilateral)
        func piece(_ seconds: Double) -> SetInput {
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: seconds, distanceM: 500)
        }
        let rows = ExerciseHistory(
            [(id: "a", date: day(0), sets: [piece(120)]), (id: "b", date: day(7), sets: [piece(116), piece(118)])],
            traits: cardio, scale: .metres)
        #expect(rows.bestPace == "1:56 /500 m")
    }
}
