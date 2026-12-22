import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Your lifts, the way History opens: a row into Runs and walks for someone
/// who has some, then Recent, what you did in the two weeks
/// up to your last workout, newest first with the day you did it; then All
/// lifts, A to Z. Each row names the lift and its est. max (or a hold's,
/// carry's or cardio's own best) and opens its page. A search shows one list
/// of what matches, runs and walks too.
struct LiftsList: View {
    let search: String

    @Environment(\.modelContext) private var context
    @Query(sort: \ExerciseStats.lastPerformedAt, order: .reverse) private var stats: [ExerciseStats]
    @State private var trends: [String: LiftTrend] = [:]
    /// The Runs and walks row's words and bars; nil until they load.
    @State private var runs: RunsAndWalksRow.Figures?
    /// The lists, worked out only when the search or the lifts change, never on each redraw.
    @State private var lists = Lists(recent: [], all: [])

    /// How far back from the last workout Recent reaches.
    static let recentDays = 14
    /// The window each lift's latest figure comes from.
    static let months = 3

    var body: some View {
        if stats.isEmpty {
            ContentUnavailableView {
                Label("Your lifts show here", systemImage: "dumbbell")
            } description: {
                Text("Each lift you log gets its own page: its est. max, your records and every workout.")
            }
        } else {
            VStack(alignment: .leading, spacing: Space.s2) {
                if !search.isEmpty {
                    if lists.all.isEmpty {
                        ContentUnavailableView.search(text: search)
                    } else {
                        rows(lists.all, showsDay: true)
                    }
                } else {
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
                    LiftListRow(stat: stat, trend: trends[stat.exerciseID], showsDay: showsDay)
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

/// One lift: its drawing and name with the day you last did it, and its
/// figure on the right, the number to read down the list. At the largest
/// sizes the figure moves under the name.
struct LiftListRow: View {
    /// "332 lb" over "Est. max".
    struct Figure: Equatable {
        let value: String
        let caption: String
    }

    let stat: ExerciseStats
    let trend: LiftTrend?
    let showsDay: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let large = typeSize.isAccessibilitySize
        let figure = Self.figure(stat, trend: trend)
        HStack(spacing: Space.s3) {
            ExerciseIcon(stat.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: stat.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(large ? 3 : 2)
                if large, let figure { figureText(figure, alignment: .leading) }
                if showsDay {
                    Text(verbatim: Self.day(stat.lastPerformedAt, now: .now))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: Space.s2)
            if !large, let figure { figureText(figure, alignment: .trailing).fixedSize() }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    private func figureText(_ figure: Figure, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: figure.value).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
            Text(verbatim: figure.caption).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    /// "127 lb" as "Est. max", "205 lb" as "Top set", "1:05" as "Longest hold", or "25 × 15" as "Best set".
    static func figure(_ stat: ExerciseStats, trend: LiftTrend?) -> Figure? {
        if let trend, let latest = trend.latest {
            if let best = trend.best {
                return Figure(value: best.text(latest, scale: trend.scale), caption: best.title)
            }
            return Figure(
                value: loadLabel(latest, whole: true),
                caption: trend.topSet ? String(localized: "Top set") : String(localized: "Est. max"))
        }
        if let best = stat.bestE1RMLb {
            return Figure(value: loadLabel(best, whole: true), caption: String(localized: "Est. max"))
        }
        return stat.bestSet.map { Figure(value: $0, caption: String(localized: "Best set")) }
    }

    /// "Today", "Yesterday", the weekday within the last week ("Fri"), else
    /// the date ("Nov 28", with the year once it isn't this one).
    nonisolated static func day(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let start = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: start, to: today).day ?? 0
        switch days {
        case ...0: return String(localized: "Today")
        case 1: return String(localized: "Yesterday")
        case 2...6: return date.formatted(.dateTime.weekday(.abbreviated))
        default:
            let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
            return sameYear
                ? date.formatted(.dateTime.month(.abbreviated).day())
                : date.formatted(.dateTime.month(.abbreviated).day().year())
        }
    }
}
