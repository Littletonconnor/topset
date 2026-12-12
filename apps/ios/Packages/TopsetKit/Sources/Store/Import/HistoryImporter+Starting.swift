import Foundation
import SwiftData
import Training

extension HistoryImporter {
    /// The e1RM a lift will start from after the import, and the set behind it:
    /// Bench Press 245 lb from 225 × 3 @ 9.
    public struct StartingNumber: Sendable, Hashable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var e1rmLb: Double
        public var loadLb: Double
        public var reps: Int
        public var rpe: Double?
        public var id: String { exerciseID }
    }

    /// The big lifts, shown first when the file has them.
    nonisolated static let mainLifts = ["back-squat", "barbell-bench-press", "deadlift", "overhead-press"]
    /// At most this many lifts in the preview.
    nonisolated static let startingLimit = 4
    /// Sets of more reps than this estimate a one-rep max poorly, so they're skipped.
    nonisolated static let startingMaxReps = 12
    /// Only sets this recent count: an e1RM from a year ago isn't where the lifter starts.
    nonisolated static let startingWindow: TimeInterval = 8 * 7 * 86_400

    /// The main lifts' starting e1RMs, or the most-logged lifts' when the file
    /// has none of the main ones. Lifts of the lifter's own are left out.
    nonisolated static func startingNumbers(_ plan: Plan) -> [StartingNumber] {
        guard let last = plan.fresh.map(\.startedAt).max() else { return [] }
        let since = last.addingTimeInterval(-Self.startingWindow)
        var best: [String: StartingNumber] = [:]
        var counts: [String: Int] = [:]
        for workout in plan.fresh {
            for item in workout.exercises {
                guard let exercise = plan.exercise(for: item) else { continue }
                counts[exercise.id, default: 0] += item.sets.count
                guard workout.startedAt >= since else { continue }
                for set in item.sets where !set.isWarmup && set.reps <= Self.startingMaxReps {
                    guard let load = set.loadLb, load > 0 else { continue }
                    let rir = set.rpe.map(RPE.repsInReserve) ?? 0
                    let e1rm = E1RM.epley(loadLb: load, reps: set.reps, rir: rir)
                    if e1rm > best[exercise.id]?.e1rmLb ?? 0 {
                        best[exercise.id] = StartingNumber(
                            exerciseID: exercise.id, name: exercise.name, e1rmLb: e1rm, loadLb: load, reps: set.reps,
                            rpe: set.rpe)
                    }
                }
            }
        }
        let main = Self.mainLifts.compactMap { best[$0] }
        if !main.isEmpty { return main }
        let order = best.keys.sorted { (counts[$0] ?? 0, $1) > (counts[$1] ?? 0, $0) }
        return order.prefix(Self.startingLimit).compactMap { best[$0] }
    }

    /// The unit a file with no unit column was in, judged against the phone's
    /// own history: the file's heaviest working set per shared lift, read as
    /// pounds, over the phone's. A median ratio near 1 means pounds; near
    /// 1 / 2.2 means kilograms. Nil when nothing is shared or it's unclear.
    /// Pass the file as read in pounds.
    public func unitFromHistory(_ file: HistoryFile) -> HistoryFile.Unit? {
        Self.unitFromHistory(file, snapshot: snapshot())
    }

    /// The same, off the main actor.
    public nonisolated static func unitFromHistory(_ file: HistoryFile, snapshot: Snapshot) -> HistoryFile.Unit? {
        let plan = makePlan(file, resolutions: [:], snapshot: snapshot)
        var fileBest: [String: Double] = [:]
        for item in file.workouts.flatMap(\.exercises) {
            guard let id = plan.exercise(for: item)?.id else { continue }
            let heaviest = item.sets.filter { !$0.isWarmup }.compactMap(\.loadLb).max() ?? 0
            fileBest[id] = max(fileBest[id] ?? 0, heaviest)
        }
        var phoneBest: [String: Double] = [:]
        for workout in snapshot.existing {
            for set in workout.sets {
                phoneBest[set.exerciseID] = max(phoneBest[set.exerciseID] ?? 0, set.loadLb ?? 0)
            }
        }
        let ratios = fileBest.compactMap { id, load -> Double? in
            guard load > 0, let phone = phoneBest[id], phone > 0 else { return nil }
            return load / phone
        }
        .sorted()
        guard !ratios.isEmpty else { return nil }
        let middle = ratios.count / 2
        let median = ratios.count.isMultiple(of: 2) ? (ratios[middle - 1] + ratios[middle]) / 2 : ratios[middle]
        if (0.85...1.15).contains(median) { return .pounds }
        if (0.40...0.50).contains(median) { return .kilograms }
        return nil
    }
}
