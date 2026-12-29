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

    @Test("one workout: each exercise once, no times, sets one line per weight with RPE under it")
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
        #expect(summary.title == "Upper")
        #expect(summary.sets == "3 sets")
        #expect(summary.lifts.map(\.id) == ["overhead-press"])
        let line = summary.lifts[0].lines[0]
        #expect(line.startedAt == nil)
        #expect(line.line.text == "95 lb × 6 · 100 lb × 6, 5")
        #expect(line.line.rpe == "RPE 7, 8, –")
    }

    @Test("the same lift in two workouts shows once, a line each with its start, earliest first")
    func twoWorkouts() {
        let summary = DaySummary([
            entry("late", "Squat", at: 12, [("back-squat", [set(240, 4), set(235, 4)])]),
            entry("early", "Squat", at: 0, [("back-squat", [set(240, 4), set(250, 4)])]),
        ])
        #expect(summary.title == "Squat, twice")
        #expect(summary.sets == "4 sets")
        #expect(summary.lifts.count == 1)
        let lines = summary.lifts[0].lines
        #expect(lines.map(\.id) == ["early", "late"])
        let allTimed = lines.allSatisfy { $0.startedAt != nil }
        #expect(allTimed)
        #expect(lines.map(\.line.text) == ["240 lb × 4 · 250 lb × 4", "240 lb × 4 · 235 lb × 4"])
    }

    @Test("a run alone has no sets to count")
    func cardio() {
        #expect(DaySummary([entry("a", "Outdoor run", at: 0, [("outdoor-run", [set(nil, nil)])])]).sets == nil)
    }

    @Test("different workouts are named in order")
    func names() {
        #expect(DaySummary.names(["Squat", "Upper"]) == "Squat · Upper")
        #expect(DaySummary.names(["Squat", "Squat", "Squat"]) == "Squat, 3 times")
        #expect(DaySummary.names([]) == nil)
    }

    @Test("holds, carries and cardio read in their own columns")
    func measuredLines() {
        func line(_ sets: [SetInput], _ id: String) -> String {
            SetLine(sets, columns: DaySummary.measuredColumns(id, sets: sets)).text
        }
        let plank = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 45)
        #expect(line([plank, plank], "plank") == "0:45, 0:45")
        let row = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 118, distanceM: 500)
        #expect(line([row], "rowing-machine") == "500 m in 1:58")
        #expect(line([set(185, 8)], "barbell-bench-press") == "185 lb × 8")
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
