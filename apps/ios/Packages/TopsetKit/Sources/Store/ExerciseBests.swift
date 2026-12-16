import Foundation
import SwiftData
import Training

/// The best estimated 1RM each lift has ever logged, read from its whole
/// history. Years of sets take a while to read, so a model actor works these
/// out off the main thread (a restore, an import), and the main actor only
/// writes them onto the lifts' figures.
public struct ExerciseBest: Sendable, Equatable {
    public var e1rmLb: Double
    /// "185 × 8 @ 9", the set it came from.
    public var setText: String
    public var at: Date
}

enum ExerciseBests {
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
                    e1rmLb: top.e1rmLb, setText: PersonalBest.setText(sets[top.setIndex]),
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
        bestSetText = best.setText
        bestAt = best.at
    }
}
