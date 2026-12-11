import Activities
import Foundation

/// Made-up training for the widget gallery and placeholders, so the lifter's
/// own data never shows before it is real.
nonisolated enum WidgetSamples {
    static let lift = WidgetSnapshot.Lift(
        id: "barbell-bench-press", name: "Bench Press", shortName: "Bench", e1rmLb: 245, changeLb: 15,
        history: [230, 232, 231, 236, 238, 240, 239, 243, 245])

    static let snapshot = WidgetSnapshot(
        writtenAt: .now,
        next: WidgetSnapshot.Session(
            name: "Push A", localDate: "", detail: "5 exercises · 15 sets", week: "Week 3 of 8",
            exercises: [
                .init(id: "barbell-bench-press", name: "Bench Press", target: "3 × 6–8", load: "185 lb"),
                .init(id: "overhead-press", name: "Overhead Press", target: "3 × 8–10", load: "105 lb"),
                .init(
                    id: "incline-dumbbell-bench-press", name: "Incline Dumbbell Bench Press", target: "3 × 10–12",
                    load: "55 lb"),
            ]),
        week: WidgetSnapshot.Week(
            done: 2, target: 4, tonnageLb: 18_450, trained: [true, false, true, false, false, false, false]),
        lifts: [lift],
        workoutRunning: false
    )
}
