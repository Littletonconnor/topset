import Foundation
import Store
import SwiftUI
import Training

extension LiftsList {
    /// Recent and the rest, each lift in one of them.
    struct Lists: Equatable {
        /// Lifts done in the two weeks up to the latest, newest first; none
        /// when that is every lift.
        let recent: [ExerciseStats]
        /// The lifts not in Recent, A to Z.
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
    static func lists(_ stats: [ExerciseStats]) -> Lists {
        let logged = stats.count
        let stats = stats.filter { !CardioExercises.isCardio($0.exerciseID) }
        let ids = recentIDs(stats.map { (id: $0.exerciseID, at: $0.lastPerformedAt) })
        // Every lift is recent: one list says it once.
        let recent = ids.count == stats.count ? [] : stats.filter { ids.contains($0.exerciseID) }
        let rest = recent.isEmpty ? stats : stats.filter { !ids.contains($0.exerciseID) }
        return Lists(recent: recent, all: rest.sorted(by: byName), hasCardio: stats.count < logged)
    }

    /// What a search finds among everything logged, cardio too, A to Z; all of it before anything is typed. As in Add
    /// exercise, it takes words in any order and a lift's other names ("rdl", "press bench").
    static func matches(_ stats: [ExerciseStats], search: String) -> [ExerciseStats] {
        guard !search.isEmpty else { return stats.sorted(by: byName) }
        let found = Set(Catalog.search(search).map(\.id))
        return stats.filter { found.contains($0.exerciseID) || $0.name.localizedStandardContains(search) }
            .sorted(by: byName)
    }

    private static func byName(_ one: ExerciseStats, _ other: ExerciseStats) -> Bool {
        one.name.localizedStandardCompare(other.name) == .orderedAscending
    }

    /// How far back a lift's row looks to say how far it has come.
    static func since(_ now: Date) -> Date {
        Calendar.current.date(byAdding: .month, value: -LiftNumber.months, to: now) ?? .distantPast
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
