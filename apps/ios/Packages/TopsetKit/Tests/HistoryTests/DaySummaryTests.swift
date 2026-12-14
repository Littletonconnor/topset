import Foundation
import Testing
import Training

@testable import History

@MainActor
@Suite("Day summary")
struct DaySummaryTests {
    private func set(_ load: Double?, _ reps: Int?, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    private func entry(_ id: String, _ name: String, at minute: Double, _ exercises: [(String, [SetInput])])
        -> DaySummary.Entry
    {
        DaySummary.Entry(
            workoutID: id, name: name, startedAt: Date(timeIntervalSince1970: 1_797_000_000 + minute * 60),
            exercises: exercises.map { .init(exerciseID: $0.0, name: $0.0, sets: $0.1) })
    }

    @Test("one workout: each exercise once, no times, the top set marked")
    func oneWorkout() {
        let summary = DaySummary([
            entry(
                "a", "Upper", at: 0,
                [
                    (
                        "overhead-press",
                        [set(45, 8, warmup: true), set(95, 6, rpe: 7), set(100, 6, rpe: 8), set(100, 5)]
                    ),
                    ("plank", []),
                ])
        ])
        #expect(summary.subtitle == "Upper · 3 sets")
        #expect(summary.lifts.map(\.id) == ["overhead-press"])
        let chips = summary.lifts[0].lines[0].chips
        #expect(summary.lifts[0].lines[0].startedAt == nil)
        #expect(chips.map(\.kind) == [.warmup, .working, .top, .working])
        #expect(chips.map(\.text) == ["45 × 8", "95 × 6 @ 7", "100 × 6 @ 8", "100 × 5"])
    }

    @Test("the same lift in two workouts shows once, a line each with its start, earliest first")
    func twoWorkouts() {
        let summary = DaySummary([
            entry("late", "Squat", at: 12, [("back-squat", [set(240, 4), set(235, 4)])]),
            entry("early", "Squat", at: 0, [("back-squat", [set(240, 4), set(250, 4)])]),
        ])
        #expect(summary.subtitle == "Squat, twice · 4 sets")
        #expect(summary.lifts.count == 1)
        let lines = summary.lifts[0].lines
        #expect(lines.map(\.id) == ["early", "late"])
        let allTimed = lines.allSatisfy { $0.startedAt != nil }
        #expect(allTimed)
        let tops = lines.flatMap(\.chips).filter { $0.kind == .top }
        #expect(tops.map(\.text) == ["250 × 4"])
    }

    @Test("different workouts are named in order")
    func names() {
        #expect(DaySummary.names(["Squat", "Upper"]) == "Squat · Upper")
        #expect(DaySummary.names(["Squat", "Squat", "Squat"]) == "Squat, 3 times")
        #expect(DaySummary.names([]) == nil)
    }

    @Test("timed and bodyweight sets read plainly")
    func text() {
        let plank = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 45)
        let weighted = SetInput(type: .working, loadLb: 25, reps: nil, rpe: nil, durationS: 90)
        #expect(DaySummary.text(plank) == "45 s")
        #expect(DaySummary.text(weighted) == "25 × 1:30")
        #expect(DaySummary.text(set(nil, 12)) == "BW × 12")
    }

    @Test("holds, carries and cardio read in their own columns")
    func measuredChips() {
        let plank = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 45)
        #expect(DaySummary.chips([plank], exerciseID: "plank").map(\.text) == ["0:45"])
        let row = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 118, distanceM: 500)
        #expect(DaySummary.chips([row], exerciseID: "rowing-machine").map(\.text) == ["500 m in 1:58"])
        #expect(DaySummary.chips([set(185, 8)], exerciseID: "barbell-bench-press").map(\.text) == ["185 × 8"])
    }

    @Test("a lift in a superset names the lifts it was done in turn with")
    func superset() {
        let at = Date(timeIntervalSince1970: 1_797_000_000)
        let summary = DaySummary([
            DaySummary.Entry(
                workoutID: "a", name: "Upper", startedAt: at,
                exercises: [
                    .init(exerciseID: "overhead-press", name: "Overhead Press", sets: [set(95, 8)]),
                    .init(exerciseID: "pull-up", name: "Pull-Up", sets: [set(nil, 8)], superset: "A"),
                    .init(exerciseID: "dip", name: "Dip", sets: [set(nil, 10)], superset: "A"),
                    .init(exerciseID: "face-pull", name: "Face Pull", sets: [], superset: "A"),
                ])
        ])
        #expect(summary.lifts.map(\.supersetWith) == [[], ["Dip"], ["Pull-Up"]])
        #expect(summary.lifts.map(\.supersetText) == [nil, "Superset with Dip", "Superset with Pull-Up"])
    }
}
