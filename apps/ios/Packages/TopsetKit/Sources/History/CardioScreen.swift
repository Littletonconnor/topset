import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Cardio, the page every run, ride, class and swim is on: the time each week
/// as bars, then each day's total under its week. A lifter who only runs and
/// walks has it in miles instead: this week's, over a dot for each day out. A day leads to its one piece, or to
/// all of them when it has more. The filter shows only runs or only walks, in
/// miles, and adds what each has of its own: the mile time one by one and the
/// records. They load off the main thread; the page draws at once.
struct CardioScreen: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {}

    @Environment(\.modelContext) private var context
    /// In miles, for runs, walks and both.
    @State private var pages: [RunKind: RunsAndWalksPage]?
    /// In time; nil until loaded, and for a lifter who only runs and walks.
    @State private var inTime: CardioPage?
    /// Every piece of it, newest first.
    @State private var cardio: [RunSummary] = []
    @State private var kind = RunKind.all
    @State private var opened: RunSummary?
    @State private var openedDay: RunDay?
    private let words = RunningWords()
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    header
                    if kind == .all, let inTime {
                        CardioTimeCard(page: inTime, words: words) { monday in
                            guard let week = inTime.week(tapped: monday) else { return }
                            Motion.animate(.scroll) { proxy.scrollTo(week, anchor: .top) }
                        }
                        LazyVStack(alignment: .leading, spacing: Space.s5) {
                            ForEach(inTime.weeks) { week in
                                section(week, longest: inTime.longest, isThisWeek: week.id == inTime.thisWeek?.id)
                            }
                        }
                    } else if let page = pages?[kind] {
                        if page.weeks.isEmpty {
                            empty
                        } else {
                            // A new filter starts with no day touched.
                            MilesDotsCard(page: page, words: words).id(kind)
                            if kind != .all { own(page) }
                            LazyVStack(alignment: .leading, spacing: Space.s5) {
                                ForEach(page.weeks) { week in
                                    section(week, isThisWeek: week.id == page.thisWeek?.id)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .titleOnScroll(String(localized: "Cardio"), after: 64)
        // A hard edge under the bar, so the big number never reads through the title.
        .scrollEdgeEffectStyle(.hard, for: .top)
        .background(Palette.bg)
        .toolbar {
            if filters.count > 1 {
                ToolbarItem(placement: .topBarTrailing) { filter }
            }
        }
        .navigationDestination(item: $opened) { run in
            page(run)
        }
        .navigationDestination(item: $openedDay) { day in
            RunDayScreen(day: day) { page($0) }
        }
        .task { await load() }
    }

    /// Whoever did the last one in its scene, with how many there are. Before
    /// the first, `empty` has the picture and this is the name alone.
    @ViewBuilder private var header: some View {
        if let pages, inTime == nil, pages[.all]?.weeks.isEmpty != false {
            Text("Cardio").font(.topsetLargeTitle).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
        } else {
            let shown = kind == .all ? cardio : cardio.filter { $0.isOnFoot && kind.includes(walk: $0.isWalk) }
            SceneCard(
                shown.first?.exerciseID ?? RunExercises.outdoor, title: Text("Cardio"),
                detail: Text(verbatim: shown.isEmpty ? " " : words.total(shown)), size: .strip
            )
            .padding(.top, Space.s2)
        }
    }

    private func load() async {
        let cardio = await RunQuery.loadCardio(from: context.container)
        let today = LocalDate.string(for: .now)
        self.cardio = cardio
        inTime = await CardioPage.page(cardio, unit: words.unit, today: today)
        pages = await RunsAndWalksPage.pages(cardio, unit: words.unit, today: today)
    }

    private func page(_ run: RunSummary) -> RunScreen {
        guard !run.isOnFoot else {
            let held = pages?[run.isWalk ? .walks : .runs]?.held(by: run, unit: words.unit) ?? []
            return RunScreen(run: run, records: held)
        }
        let kind = cardio.filter { $0.exerciseID == run.exerciseID }
        return RunScreen(run: run, records: CardioPiece.records(heldBy: run, among: kind), total: kind.count)
    }

    /// Everything, then runs and walks when there are some. The filter shows
    /// only once there is something to leave out.
    private var filters: [RunKind] {
        let some = [RunKind.runs, .walks].filter { pages?[$0]?.weeks.isEmpty == false }
        return some.isEmpty || (some.count == 1 && inTime == nil) ? [] : [.all] + some
    }

    private var filter: some View {
        Menu {
            Picker("Show", selection: $kind) {
                ForEach(filters, id: \.self) { Text(verbatim: words.filter($0)).tag($0) }
            }
        } label: {
            Label("Filter", systemImage: "line.3.horizontal.decrease")
        }
        .accessibilityValue(Text(verbatim: words.filter(kind)))
    }

    private var empty: some View {
        SceneCard(
            "outdoor-run", title: Text("Your cardio shows here"),
            detail: Text("Start one from Train, or let the ones your watch saves to Apple Health come in."))
    }

    /// What only runs, or only walks, have: the mile time one by one, and the records.
    @ViewBuilder
    private func own(_ page: RunsAndWalksPage) -> some View {
        PaceCard(paces: page.paces, walks: kind == .walks, words: words)
        RecordsCard(
            records: LiftRecords(
                cells: page.records.map {
                    LiftRecords.Cell(title: $0.title, value: $0.value, unit: nil, detail: $0.detail, isNew: $0.isNew)
                }))
    }

    private func section(_ week: RunsAndWalksPage.Week, isThisWeek: Bool) -> some View {
        CardioWeekSection(
            id: week.id, start: week.start, isThisWeek: isThisWeek, total: scale.text(week.metres), days: week.days,
            onOpen: open
        ) { RunListRow(day: $0, words: words) }
    }

    private func section(_ week: CardioPage.Week, longest: Double, isThisWeek: Bool) -> some View {
        CardioWeekSection(
            id: week.id, start: week.start, isThisWeek: isThisWeek, total: lengthText(week.seconds), days: week.days,
            onOpen: open
        ) { CardioListRow(day: $0, longest: longest, words: words) }
    }

    private func open(_ day: RunDay) {
        if let run = day.only { opened = run } else { openedDay = day }
    }
}

/// One week of Cardio: its name and total, then a row for each day in one card.
/// This week's total is the page's first number, so it isn't said again.
private struct CardioWeekSection<Row: View>: View {
    let id: String
    let start: Date
    let isThisWeek: Bool
    let total: String
    let days: [RunDay]
    let onOpen: (RunDay) -> Void
    @ViewBuilder let row: (RunDay) -> Row

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: isThisWeek ? String(localized: "This week") : WeekSets.weekText(start))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                if !isThisWeek {
                    Text(verbatim: total)
                        .font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .padding(.horizontal, Space.s1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(days) { day in
                    if day.id != days.first?.id {
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    }
                    Button {
                        onOpen(day)
                    } label: {
                        row(day)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
        .id(id)
    }
}
