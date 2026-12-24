import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Your lifts, the way History opens: whether you are stronger than two months
/// ago, once there is enough to say; a row into Runs and walks for someone
/// who has some, then Recent, what you did in the two weeks
/// up to your last workout, newest first with the day you did it; then All
/// lifts, A to Z. Each row names the lift and its est. max (or a hold's,
/// carry's or cardio's own best) and opens its page. A search shows one list
/// of what matches, runs and walks too.
struct LiftsList: View {
    let search: String
    /// Starts a workout, for a lifter with nothing here yet.
    let onStart: () -> Void
    /// Brings workouts in from another app.
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @Query(sort: \ExerciseStats.lastPerformedAt, order: .reverse) private var stats: [ExerciseStats]
    @State private var trends: [String: LiftTrend] = [:]
    /// "Stronger than in October"; nil until two lifts go back far enough.
    @State private var strength: StrengthAnswer?
    /// The plates each barbell lift's best set had on each side.
    @State private var bars: [String: [Double]] = [:]
    /// The Runs and walks card's words; nil until they load.
    @State private var runs: RunsAndWalksRow.Figures?
    /// The lists, worked out only when the search or the lifts change, never on each redraw.
    @State private var lists = Lists(recent: [], all: [])

    /// How far back from the last workout Recent reaches.
    static let recentDays = 14
    /// The window each lift's latest figure comes from.
    static let months = 6

    var body: some View {
        if stats.isEmpty {
            NoLiftsYet(onStart: onStart, onImport: onImport)
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                if !search.isEmpty {
                    if lists.all.isEmpty {
                        SceneCard(
                            "front-rack-carry", title: Text("Try a shorter name"),
                            detail: Text("Nothing you've logged matches “\(search)”."))
                    } else {
                        rows(lists.all, showsDay: true)
                    }
                } else {
                    if let strength {
                        NavigationLink(value: ExerciseScreen.Route(strength.exerciseID)) {
                            StrengthAnswerCard(answer: strength)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, Space.s4)
                    }
                    if lists.hasRuns {
                        header("Runs and walks")
                        NavigationLink(value: RunsAndWalksScreen.Route()) { RunsAndWalksRow(figures: runs) }
                            .buttonStyle(.plain)
                            .padding(.bottom, Space.s4)
                    }
                    if !lists.recent.isEmpty {
                        header("Recent")
                        rows(lists.recent, showsDay: true)
                            .padding(.bottom, Space.s4)
                    }
                    // Alone, the full list carries the days Recent would.
                    if !lists.all.isEmpty {
                        if lists.titlesAll { header("All lifts") }
                        rows(lists.all, showsDay: lists.recent.isEmpty)
                    }
                }
            }
            .task(id: stats.map(\.lastPerformedAt)) {
                let start = Calendar.current.date(byAdding: .month, value: -Self.months, to: .now) ?? .distantPast
                trends = await LiftTrendQuery.load(since: start, from: context.container)
                strength = StrengthAnswer(Array(trends.values), now: .now)
                let best: [String: Double] = stats.reduce(into: [:]) { loads, stat in
                    loads[stat.exerciseID] = stat.bestLoadLb
                }
                let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
                bars = await LiftLoad.bars(best, gym: gym)
            }
            .task(id: stats.filter { Self.isRunOrWalk($0.exerciseID) }.map(\.lastPerformedAt)) {
                let ran = await RunQuery.load(from: context.container)
                let walked = await RunQuery.load(from: context.container, walks: true)
                runs = await RunsAndWalksRow.Figures.of(ran + walked, now: .now)
            }
            .onChange(of: Arrangement(search: search, ids: stats.map(\.exerciseID)), initial: true) {
                lists = Self.lists(stats, search: search)
            }
        }
    }

    private func header(_ title: LocalizedStringKey) -> some View {
        Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink)
            .padding(.horizontal, Space.s1)
            .accessibilityAddTraits(.isHeader)
    }

    private func rows(_ lifts: [ExerciseStats], showsDay: Bool) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, stat in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, 68) }
                NavigationLink(value: ExerciseScreen.Route(stat.exerciseID)) {
                    LiftListRow(
                        stat: stat, trend: trends[stat.exerciseID], bar: bars[stat.exerciseID], showsDay: showsDay)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }

    /// What the lists depend on, so they are worked out again only when one changes.
    private struct Arrangement: Equatable {
        let search: String
        let ids: [String]
    }

    /// Runs and walks have a page of their own, so the lift lists leave them out.
    private static func isRunOrWalk(_ exerciseID: String) -> Bool {
        RunExercises.isRun(exerciseID) || RunExercises.isWalk(exerciseID)
    }

    /// Recent and All lifts.
    struct Lists: Equatable {
        /// Lifts done in the two weeks up to the latest, newest first; none
        /// while searching, or when that is every lift.
        let recent: [ExerciseStats]
        /// Every lift A to Z, or everything a search matches.
        let all: [ExerciseStats]
        /// Whether a run or walk is logged, which puts their row above the lifts.
        var hasRuns = false
        /// "All lifts" needs its title only under another list.
        var titlesAll: Bool { hasRuns || !recent.isEmpty }

        static func == (lhs: Lists, rhs: Lists) -> Bool {
            lhs.recent.map(\.exerciseID) == rhs.recent.map(\.exerciseID)
                && lhs.all.map(\.exerciseID) == rhs.all.map(\.exerciseID) && lhs.hasRuns == rhs.hasRuns
        }
    }

    /// Splits the lifts, newest first as stored, into the two lists.
    static func lists(_ stats: [ExerciseStats], search: String) -> Lists {
        let byName: (ExerciseStats, ExerciseStats) -> Bool = {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        guard search.isEmpty else {
            return Lists(recent: [], all: stats.filter { $0.name.localizedStandardContains(search) }.sorted(by: byName))
        }
        let logged = stats.count
        let stats = stats.filter { !isRunOrWalk($0.exerciseID) }
        let ids = recentIDs(stats.map { (id: $0.exerciseID, at: $0.lastPerformedAt) })
        // Every lift is recent: one list says it once.
        let recent = ids.count == stats.count ? [] : stats.filter { ids.contains($0.exerciseID) }
        return Lists(recent: recent, all: stats.sorted(by: byName), hasRuns: stats.count < logged)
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
