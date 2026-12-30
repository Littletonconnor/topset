import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// History's first page: how many lifts are up, over a pin for each done lately; names to check after an import; a row
/// into Cardio for someone who has some; then Recent, what you did in the two weeks up to your last workout, newest
/// first; then the other lifts, A to Z. Each row names the lift, how far it has come and the weight its page leads with
/// (or its reps, time or distance), and opens that page.
struct LiftsList: View {
    /// Starts a workout, for a lifter with nothing here yet.
    let onStart: () -> Void
    /// Brings workouts in from another app.
    let onImport: () -> Void
    /// Opens a lift's page.
    let onOpen: (String) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.skyTime) private var skyTime
    @Query(sort: [SortDescriptor(\ExerciseStats.lastPerformedAt, order: .reverse), SortDescriptor(\.name)])
    private var stats: [ExerciseStats]
    @Query(HistoryImporter.unchecked) private var unchecked: [ImportBatch]
    /// The top of the page; nil until the lifts are read.
    @State private var sky: HistorySky?
    /// Where each lift is and how far it has come, for its row; nil until they are read.
    @State private var standings: [String: LiftListRow.Standing]?
    /// The Cardio card's words; nil until they load.
    @State private var cardio: CardioCard.Figures?
    /// What the lifts' figures and the Cardio card were last worked out from.
    @State private var liftsMark: PhoneMark?
    @State private var cardioMark: PhoneMark?
    /// The lists, worked out only when the lifts change, never on each redraw.
    @State private var lists = Lists(recent: [], all: [])

    /// How far back from the last workout Recent reaches.
    static let recentDays = 14

    var body: some View {
        page
            .task(id: stats.map(\.lastPerformedAt)) { await readLifts() }
            .task(id: stats.filter { CardioExercises.isCardio($0.exerciseID) }.map(\.lastPerformedAt)) {
                await readCardio()
            }
            .onChange(of: stats.map(\.exerciseID), initial: true) {
                lists = Self.lists(stats)
            }
    }

    @ViewBuilder
    private var page: some View {
        if stats.isEmpty {
            plain { NoLiftsYet(onStart: onStart, onImport: onImport) }
        } else {
            let light = TrailLight(at: skyTime ?? .now)
            SkyPage(title: String(localized: "History"), light: light, spacing: Space.s2) { place in
                HistoryHeader(sky: sky, lifterID: lifterID, place: place, light: light, onOpen: onOpen)
            } rest: {
                content
            }
            // Only with lifts to find.
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: LiftSearchScreen.Route()) {
                        Label("Search your lifts", systemImage: "magnifyingglass")
                    }
                }
            }
        }
    }

    /// The page with nothing to picture, before the first lift.
    private func plain(@ViewBuilder _ content: () -> some View) -> some View {
        ScrollView {
            content()
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("History")
        .toolbarTitleDisplayMode(.inlineLarge)
    }

    /// Whoever did the last lift or cardio, once it is known that no lift has weight to stack.
    private var lifterID: String? {
        let lifts = stats.filter { !CardioExercises.isCardio($0.exerciseID) }
        guard let lift = lifts.first else { return stats.first?.exerciseID }
        return sky?.pins.isEmpty == true ? lift.exerciseID : nil
    }

    @ViewBuilder
    private var content: some View {
        // At the largest text the ground has no room for it.
        if typeSize.isAccessibilitySize, let note = sky?.note {
            Text(verbatim: note).font(.topsetBody).foregroundStyle(Palette.ink2).padding(.bottom, Space.s4)
        }
        if !unchecked.isEmpty {
            NamesToCheckRow(count: unchecked.reduce(0) { $0 + $1.namesToCheck })
                .padding(.bottom, Space.s4)
        }
        if lists.hasCardio {
            header("Cardio", isFirst: unchecked.isEmpty)
            NavigationLink(value: CardioScreen.Route()) { CardioCard(figures: cardio) }
                .buttonStyle(.plain)
                .padding(.bottom, Space.s4)
        }
        if !lists.recent.isEmpty {
            header("Recent", isFirst: unchecked.isEmpty && !lists.hasCardio)
            LiftRows(lifts: lists.recent, standings: standings)
                .padding(.bottom, Space.s4)
        }
        if !lists.all.isEmpty {
            if let title = lists.restTitle { header(title) }
            LiftRows(lifts: lists.all, standings: standings)
        }
    }

    private func readLifts() async {
        // Coming back to History with nothing saved since keeps what it shows.
        let mark = PhoneMark(LocalDate.string(for: .now))
        guard mark != liftsMark, !stats.isEmpty else { return }
        let trends = await LiftTrendQuery.load(since: Self.since(.now), from: context.container)
        let read = await LiftListRow.Standing.all(trends, now: .now)
        let answer = StrengthAnswer(
            trends.values.compactMap { trend in
                read[trend.exerciseID].map { StrengthAnswer.Lift(trend: trend, number: $0.number) }
            }, now: .now)
        let first = Diagnostics.attempt { try context.fetch(WorkoutQuery.first()) }?.first?.startedAt
        let lifts = stats.filter { !CardioExercises.isCardio($0.exerciseID) }
        sky = HistorySky(
            lifts.map { .init(id: $0.exerciseID, standing: read[$0.exerciseID]) }, answer: answer, first: first)
        standings = read
        if !Task.isCancelled { liftsMark = mark }
    }

    private func readCardio() async {
        let mark = PhoneMark(LocalDate.string(for: .now))
        guard mark != cardioMark, !stats.isEmpty else { return }
        cardio = await CardioCard.Figures.of(await RunQuery.loadCardio(from: context.container), now: .now)
        if !Task.isCancelled { cardioMark = mark }
    }

    /// - Parameter isFirst: it opens the page, whose rounded top needs more room over words than over a card.
    private func header(_ title: LocalizedStringKey, isFirst: Bool = false) -> some View {
        Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink)
            .padding(.horizontal, Space.s1)
            .padding(.top, isFirst ? SkyPlace.overTitle : 0)
            .accessibilityAddTraits(.isHeader)
    }
}
