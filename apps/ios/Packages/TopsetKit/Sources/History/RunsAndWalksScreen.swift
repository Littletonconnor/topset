import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Runs and walks, the page every run and walk leads to: the distance each
/// week as bars, then each day's total under its week, with a bar as long as its
/// distance. A day leads to its run or walk, or to all of them when it has more. The filter shows only runs or only walks, and adds what each has
/// of its own: the mile time one by one and the records. They load off the
/// main thread; the page draws at once.
struct RunsAndWalksScreen: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {}

    @Environment(\.modelContext) private var context
    @State private var pages: [RunKind: RunsAndWalksPage]?
    @State private var kind = RunKind.all
    @State private var opened: RunSummary?
    @State private var openedDay: RunDay?
    private let words = RunningWords()
    private let scale = DistanceUnit.long

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text("Runs and walks").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    if let page = pages?[kind] {
                        if page.weeks.isEmpty {
                            empty
                        } else {
                            miles(page) { monday in
                                guard let week = page.week(tapped: monday) else { return }
                                Motion.animate(.scroll) { proxy.scrollTo(week, anchor: .top) }
                            }
                            if kind != .all { own(page) }
                            LazyVStack(alignment: .leading, spacing: Space.s5) {
                                ForEach(page.weeks) { week in
                                    section(week, longest: page.longest, isThisWeek: week.id == page.thisWeek?.id)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .titleOnScroll(String(localized: "Runs and walks"), after: 48)
        .background(Palette.bg)
        .toolbar {
            if hasBoth {
                ToolbarItem(placement: .topBarTrailing) { filter }
            }
        }
        .navigationDestination(item: $opened) { run in
            RunScreen(run: run, records: records(run))
        }
        .navigationDestination(item: $openedDay) { day in
            RunDayScreen(day: day, records: { records($0) })
        }
        .task { await load() }
    }

    private func load() async {
        let runs = await RunQuery.load(from: context.container)
        let walks = await RunQuery.load(from: context.container, walks: true)
        pages = await RunsAndWalksPage.pages(runs + walks, unit: words.unit, today: LocalDate.string(for: .now))
    }

    private func records(_ run: RunSummary) -> [RunsAndWalksPage.Record] {
        pages?[run.isWalk ? .walks : .runs]?.held(by: run, unit: words.unit) ?? []
    }

    /// The filter helps only once there is something to leave out.
    private var hasBoth: Bool {
        pages?[.runs]?.weeks.isEmpty == false && pages?[.walks]?.weeks.isEmpty == false
    }

    private var filter: some View {
        Menu {
            Picker("Show", selection: $kind) {
                ForEach(RunKind.allCases, id: \.self) { Text(verbatim: words.filter($0)).tag($0) }
            }
        } label: {
            Label("Filter", systemImage: "line.3.horizontal.decrease")
        }
        .accessibilityValue(Text(verbatim: words.filter(kind)))
    }

    private var empty: some View {
        ContentUnavailableView(
            "Your runs and walks show here", systemImage: "figure.run",
            description: Text(
                "Start one from Programs, or let the ones your watch saves to Apple Health come in."))
    }

    /// This week's distance as the one big number, over the last 12 weeks.
    private func miles(_ page: RunsAndWalksPage, onTap: @escaping (String) -> Void) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("This week").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: scale.text(page.thisWeek?.metres ?? 0))
                        .numberStyle(.hero).foregroundStyle(Palette.ink)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    if let week = page.thisWeek, week.metres > 0 {
                        Text(verbatim: words.week(week)).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
                if page.chart.contains(where: { $0.metres > 0 }) {
                    MilesChart(weeks: page.chart, onTap: onTap)
                    HStack(spacing: Space.s4) {
                        if page.chart.contains(where: { $0.runs > 0 }) { key("Runs", Palette.dataRun) }
                        if page.chart.contains(where: { $0.walks > 0 }) { key("Walks", Palette.dataWalk) }
                    }
                }
            }
        }
    }

    private func key(_ title: LocalizedStringKey, _ color: Color) -> some View {
        HStack(spacing: Space.s1) {
            Circle().fill(color).frame(width: 8, height: 8).accessibilityHidden(true)
            Text(title).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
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

    private func section(_ week: RunsAndWalksPage.Week, longest: Double, isThisWeek: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: isThisWeek ? String(localized: "This week") : WeekSets.weekText(week.start))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text(verbatim: scale.text(week.metres))
                    .font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(week.days) { day in
                    if day.id != week.days.first?.id {
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    }
                    Button {
                        if let run = day.only { opened = run } else { openedDay = day }
                    } label: {
                        RunListRow(day: day, longest: longest, words: words)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
        .id(week.id)
    }
}
