import Foundation
import SwiftData
import Training

/// The best estimated 1RM each lift has ever logged, read from its whole
/// history. Years of sets take a while to read, so a model actor works these
/// out off the main thread (a restore, an import), and the main actor only
/// writes them onto the lifts' figures.
public struct ExerciseBest: Sendable, Equatable {
    public var e1rmLb: Double
    /// The set it came from.
    public var set: SetInput
    public var at: Date
}

enum ExerciseBests {
    /// The same as `find`, on a context of its own off the main actor.
    @concurrent
    static func load(for exerciseIDs: Set<String>, from container: ModelContainer) async -> [String: ExerciseBest] {
        find(for: exerciseIDs, in: ModelContext(container))
    }

    /// Each lift's best over every finished workout on the phone. A lift the
    /// catalog doesn't know, or with nothing that counts, is left out.
    static func find(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: ExerciseBest] {
        var found: [String: ExerciseBest] = [:]
        for id in exerciseIDs {
            guard let traits = Catalog.exercise(id)?.traits else { continue }
            let history = ExerciseStatsQuery.exposures(of: id, before: .distantFuture, in: context, limit: .max)
            for exposure in history {
                let sets = exposure.orderedSets.filter(\.isLogged).map(\.input)
                guard let top = E1RM.best(sets, tracking: traits.tracking, loadingType: traits.loadingType),
                    top.e1rmLb > (found[id]?.e1rmLb ?? 0)
                else { continue }
                found[id] = ExerciseBest(
                    e1rmLb: top.e1rmLb, set: sets[top.setIndex],
                    at: exposure.workout?.startedAt ?? .distantPast)
            }
        }
        return found
    }
}

extension ExerciseStats {
    /// Takes a best found elsewhere when it beats the one held.
    func keep(_ best: ExerciseBest?) {
        guard let best, best.e1rmLb > (bestE1RMLb ?? 0) else { return }
        bestE1RMLb = best.e1rmLb
        setBest(best.set)
        bestAt = best.at
    }
}
