import Foundation
import Store
import SwiftUI
import Training

extension LiftsList {
    /// Recent and the rest, each lift in one of them.
    struct Lists: Equatable {
        /// Lifts done in the two weeks up to the latest, newest first; none
        /// while searching, or when that is every lift.
        let recent: [ExerciseStats]
        /// The lifts not in Recent, A to Z, or everything a search matches.
        let all: [ExerciseStats]
        /// Whether any cardio is logged, which puts its card above the lifts.
        var hasCardio = false
        /// The rest needs a title only under something else.
        var restTitle: LocalizedStringKey? { recent.isEmpty ? (hasCardio ? "All lifts" : nil) : "Other lifts" }

        static func == (lhs: Lists, rhs: Lists) -> Bool {
            lhs.recent.map(\.exerciseID) == rhs.recent.map(\.exerciseID)
                && lhs.all.map(\.exerciseID) == rhs.all.map(\.exerciseID) && lhs.hasCardio == rhs.hasCardio
        }
    }

    /// Splits the lifts, newest first as stored, into the two lists. Cardio has a page of its own, so they leave it out.
    static func lists(_ stats: [ExerciseStats], search: String) -> Lists {
        let byName: (ExerciseStats, ExerciseStats) -> Bool = {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        guard search.isEmpty else {
            // As in Add exercise: any order of words, and a lift's other names ("rdl", "press bench").
            let found = Set(Catalog.search(search).map(\.id))
            let matches = stats.filter { found.contains($0.exerciseID) || $0.name.localizedStandardContains(search) }
            return Lists(recent: [], all: matches.sorted(by: byName))
        }
        let logged = stats.count
        let stats = stats.filter { !CardioExercises.isCardio($0.exerciseID) }
        let ids = recentIDs(stats.map { (id: $0.exerciseID, at: $0.lastPerformedAt) })
        // Every lift is recent: one list says it once.
        let recent = ids.count == stats.count ? [] : stats.filter { ids.contains($0.exerciseID) }
        let rest = recent.isEmpty ? stats : stats.filter { !ids.contains($0.exerciseID) }
        return Lists(recent: recent, all: rest.sorted(by: byName), hasCardio: stats.count < logged)
    }

    /// The lifts done within `recentDays` of the latest one, so a lifter back
    /// from a break still sees what they did last.
    static func recentIDs(_ lifts: [(id: String, at: Date)]) -> Set<String> {
        guard let latest = lifts.map(\.at).max(),
            let from = Calendar.current.date(byAdding: .day, value: -recentDays, to: latest)
        else { return [] }
        return Set(lifts.filter { $0.at > from }.map(\.id))
    }
}
