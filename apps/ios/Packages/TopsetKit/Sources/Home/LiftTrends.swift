import Activities
import Foundation
import Store
import SwiftData
import Training

/// The lifts the One lift widget can show: each lift's estimated one-rep max
/// at each workout over six months, ordered by how much it was trained in the
/// last 90 days, so the widget starts on the most-trained lift.
nonisolated enum LiftTrends {
    static let historyDays = 182
    static let rankingDays = 90
    static let limit = 8

    /// Reads the six months on a context of its own, off the main actor: with
    /// a year of training it is the most work any launch does. The workouts and
    /// their sets come in two reads, not one for every exercise.
    @concurrent
    static func load(from container: ModelContainer, now: Date) async -> [WidgetSnapshot.Lift] {
        let context = ModelContext(container)
        let since = now.addingTimeInterval(-Double(historyDays) * 86_400)
        let window = DateInterval(start: min(since, now), end: now)
        var finished = WorkoutQuery.completed(in: window)
        finished.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = HomeData.read { try context.fetch(finished) } ?? []
        let sets = HomeData.read { try context.fetch(WorkoutQuery.sets(in: window)) } ?? []
        let gyms = HomeData.read { try context.fetch(FetchDescriptor<Gym>()) } ?? []
        let gym = gyms.first(where: \.isDefault)?.input ?? WeightUnit.current.standardGym
        return lifts(from: workouts, sets: WorkoutQuery.logged(sets), now: now, gym: gym)
    }

    /// - Parameters:
    ///   - workouts: finished workouts from the last six months, any order.
    ///   - logged: their logged sets by exercise.
    ///   - gym: whose plates the best sets are drawn with.
    static func lifts(
        from workouts: [Workout], sets logged: [PersistentIdentifier: [WorkoutSet]], now: Date,
        gym: GymInput = WeightUnit.current.standardGym
    ) -> [WidgetSnapshot.Lift] {
        let rankFrom = now.addingTimeInterval(-Double(rankingDays) * 86_400)
        var sets: [String: Int] = [:]
        var points: [String: [(date: Date, e1rm: Double, set: SetInput)]] = [:]
        var names: [String: String] = [:]
        for workout in workouts {
            for exercise in workout.exercises {
                let work = (logged[exercise.persistentModelID] ?? []).filter(\.type.isWork)
                guard !work.isEmpty, let traits = Catalog.exercise(exercise.exerciseID)?.traits else { continue }
                if workout.startedAt >= rankFrom { sets[exercise.exerciseID, default: 0] += work.count }
                let inputs = work.map(\.input)
                guard let best = E1RM.best(inputs, tracking: traits.tracking, loadingType: traits.loadingType)
                else { continue }
                points[exercise.exerciseID, default: []].append((workout.startedAt, best.e1rmLb, inputs[best.setIndex]))
                names[exercise.exerciseID] = exercise.name
            }
        }
        let ranked = points.keys.sorted { (sets[$0] ?? 0, $1) > (sets[$1] ?? 0, $0) }
        return ranked.prefix(limit).compactMap { id in
            let sessions = (points[id] ?? []).sorted { $0.date < $1.date }
            // The best of three workouts at each one, the line the lift's page draws.
            let history = sessions.indices.map { index in
                let recent = sessions[max(0, index + 1 - ExerciseHistory.trendWindow)...index]
                return ((recent.map(\.e1rm).max() ?? 0) * 10).rounded() / 10
            }
            guard let latest = history.last, let name = names[id] else { return nil }
            let change = history.count > 1 ? latest - (history.first ?? latest) : nil
            let top = sessions.max { $0.e1rm < $1.e1rm }?.set
            var plates: [Double]?
            if case .bar(let sides) = LiftLoad(Catalog.exercise(id), loadLb: top?.loadLb, gym: gym) { plates = sides }
            return WidgetSnapshot.Lift(
                id: id, name: name, shortName: shortName(name), e1rmLb: latest, changeLb: change, history: history,
                last: sessions.last.map { PersonalBest.setText($0.set) }, best: top.map(PersonalBest.setText),
                unit: WeightUnit.current == .kilograms ? WeightUnit.kilograms.symbol : nil, plates: plates)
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
