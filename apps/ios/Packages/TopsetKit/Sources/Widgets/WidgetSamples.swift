import Activities
import Foundation

/// Made-up training for the widget gallery and placeholders, so the lifter's
/// own data never shows before it is real.
nonisolated enum WidgetSamples {
    static let lift = WidgetSnapshot.Lift(
        id: "barbell-bench-press", name: "Bench Press", shortName: "Bench", e1rmLb: 268, changeLb: 12,
        history: [256, 255, 258, 257, 260, 262, 261, 264, 266, 268], last: "225 × 6 @ 8", best: "235 × 4",
        plates: [45, 45, 5])

    static let session = WidgetSnapshot.Session(
        name: "Deadlift", localDate: "", detail: "5 exercises · 14 sets", week: "Week 3 of 8",
        exercises: [
            .init(id: "deadlift", name: "Deadlift", target: "3 × 3–5", load: "315"),
            .init(id: "barbell-row", name: "Barbell Row", target: "3 × 8 @ 7–8", load: nil),
            .init(id: "pull-up", name: "Pull-Up", target: "3 × 6–10 @ 8", load: nil),
            .init(id: "romanian-deadlift", name: "Romanian Deadlift", target: "2 × 8 @ 7", load: nil),
            .init(id: "plank", name: "Plank", target: "3 × 45 s", load: nil),
        ],
        minutes: 45)

    static let week = WidgetSnapshot.Week(
        done: 2, target: 4, trained: [true, true, false, false, false, false, false],
        planned: [true, true, true, false, true, false, false],
        start: Calendar(identifier: .iso8601).dateInterval(of: .weekOfYear, for: .now)?.start, next: "Deadlift today",
        plates: ["Bench", "Squat"])

    static let snapshot = WidgetSnapshot(writtenAt: .now, next: session, week: week, lifts: [lift])

    static let running = WidgetSnapshot.Running(
        name: "Deadlift", startedAt: .now.addingTimeInterval(-18 * 60), setsDone: 4, setsTotal: 13,
        exerciseID: "deadlift", exercise: "Deadlift", setText: "Set 2 of 3", figure: "315 × 5")

    static let runningSnapshot = WidgetSnapshot(
        writtenAt: .now, next: session, week: week, lifts: [lift], running: running)
}
