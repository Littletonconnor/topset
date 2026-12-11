import Activities
import Foundation
import Store
import Training

/// The lifts the One lift widget can show: each lift's estimated one-rep max
/// per workout over six months, ordered by how much it was trained in the
/// last 90 days, so the widget starts on the most-trained lift.
enum LiftTrends {
    static let historyDays = 182
    static let rankingDays = 90
    static let limit = 8

    /// - Parameter workouts: finished workouts from the last six months, any order.
    static func lifts(from workouts: [Workout], now: Date) -> [WidgetSnapshot.Lift] {
        let rankFrom = now.addingTimeInterval(-Double(rankingDays) * 86_400)
        var sets: [String: Int] = [:]
        var points: [String: [(Date, Double)]] = [:]
        var names: [String: String] = [:]
        for workout in workouts {
            for exercise in workout.exercises {
                let logged = exercise.sets.filter { $0.isLogged && $0.type != .warmup }
                guard !logged.isEmpty, let traits = Catalog.exercise(exercise.exerciseID)?.traits else { continue }
                if workout.startedAt >= rankFrom { sets[exercise.exerciseID, default: 0] += logged.count }
                guard
                    let best = E1RM.best(
                        logged.map(\.input), tracking: traits.tracking, loadingType: traits.loadingType)
                else { continue }
                points[exercise.exerciseID, default: []].append((workout.startedAt, best.e1rmLb))
                names[exercise.exerciseID] = exercise.name
            }
        }
        let ranked = points.keys.sorted { (sets[$0] ?? 0, $1) > (sets[$1] ?? 0, $0) }
        return ranked.prefix(limit).compactMap { id in
            let history = (points[id] ?? []).sorted { $0.0 < $1.0 }.map { ($0.1 * 10).rounded() / 10 }
            guard let latest = history.last, let name = names[id] else { return nil }
            let change = history.count > 1 ? latest - (history.first ?? latest) : nil
            return WidgetSnapshot.Lift(
                id: id, name: name, shortName: shortName(name), e1rmLb: latest, changeLb: change, history: history)
        }
    }

    /// "Bench" for "Bench Press": the first word, unless it says too little.
    static func shortName(_ name: String) -> String {
        let words = name.split(separator: " ").map(String.init)
        guard let first = words.first, words.count > 1 else { return name }
        let vague: Set<String> = [
            "Barbell", "Dumbbell", "Cable", "Machine", "Romanian", "Front", "Back", "Incline", "Seated",
        ]
        return vague.contains(first) ? words.prefix(2).joined(separator: " ") : first
    }
}
