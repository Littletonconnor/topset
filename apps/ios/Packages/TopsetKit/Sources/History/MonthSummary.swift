import Foundation
import Store
import Training

/// What History shows for a month, worked out once when its workouts change
/// so the view only reads: the month's totals and one row per workout.
struct MonthSummary {
    struct Row: Identifiable {
        let workout: Workout
        let name: String
        let date: Date
        /// "52 min · 15 sets · 20.9k lb".
        let detail: String
        /// "Back Squat 260 × 4": the heaviest working set, when one has a weight.
        let topSet: String?

        var id: Workout.ID { workout.id }
    }

    /// A logged working set with a weight, for picking the top set.
    struct LoggedSet {
        let name: String
        let loadLb: Double
        let reps: Int
    }

    var rows: [Row] = []
    var workouts = 0
    var workingSets = 0
    var tonnageLb = 0.0
    /// "2.1 a week" once there is a workout.
    var perWeek: String?

    init() {}

    init(_ workouts: [Workout], interval: DateInterval, now: Date) {
        for workout in workouts {
            let figures = WorkoutQuery.figures(of: workout)
            self.workingSets += figures.workingSets
            tonnageLb += figures.tonnageLb
            rows.append(
                Row(
                    workout: workout, name: workout.name, date: workout.startedAt,
                    detail: Self.detail(figures),
                    topSet: Self.topSet(Self.sets(of: workout))
                ))
        }
        self.workouts = workouts.count
        let rate = MonthGrid.perWeek(sessions: workouts.count, in: interval, now: now)
        perWeek = workouts.isEmpty ? nil : "\(decimalText(rate)) a week"
    }

    /// Changes whenever a workout in the month does.
    static func key(_ workouts: [Workout]) -> [String] {
        workouts.map { "\($0.id):\($0.rev)" }
    }

    /// "52 min · 15 sets · 20.9k lb"; an imported workout with no length leaves it out.
    static func detail(_ figures: WorkoutFigures) -> String {
        let minutes = figures.durationSeconds / 60
        let length = minutes > 0 ? "\(minutes) min" : nil
        let sets = figures.workingSets == 1 ? "1 set" : "\(figures.workingSets) sets"
        let volume = figures.tonnageLb > 0 ? "\(FigureText.tonnage(figures.tonnageLb)) lb" : nil
        return [length, sets, volume].compactMap { $0 }.joined(separator: " · ")
    }

    /// The heaviest set, and the most reps at that weight: "Back Squat 260 × 4".
    static func topSet(_ sets: [LoggedSet]) -> String? {
        let best = sets.filter { $0.loadLb > 0 && $0.reps > 0 }.max { lhs, rhs in
            lhs.loadLb == rhs.loadLb ? lhs.reps < rhs.reps : lhs.loadLb < rhs.loadLb
        }
        return best.map { "\($0.name) \(decimalText($0.loadLb)) × \($0.reps)" }
    }

    private static func sets(of workout: Workout) -> [LoggedSet] {
        workout.exercises.flatMap { exercise in
            let name = Catalog.name(exercise.exerciseID)
            return exercise.sets.compactMap { set -> LoggedSet? in
                guard set.isLogged, set.type == .working, let load = set.loadLb, let reps = set.reps else { return nil }
                return LoggedSet(name: name, loadLb: load, reps: reps)
            }
        }
    }
}
