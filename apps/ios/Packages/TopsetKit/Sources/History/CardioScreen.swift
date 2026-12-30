import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Cardio: a rack with one thing on it for each workout lately, a shelf for each kind
/// that opens its page, then a card of charts, all of them over the one span the switch
/// picks, and the latest. Runs, walks, rides and every machine, class or
/// swim have this same page of their own. It loads off the main thread, every span at once.
struct CardioScreen: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {}

    /// Nil for all of it, which is the one kind's page for a lifter with only one.
    var kind: CardioGroup?

    /// The span picked last, on every cardio page. No dot in it: `@AppStorage` misses changes to a key that has one.
    static let spanKey = "cardioSpan"

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.stepsAccess) private var stepsAccess
    @AppStorage(spanKey) private var span = CardioSpan.week
    /// Nil until loaded.
    @State private var page: CardioPage?
    /// The note pinned to the last one ("Seat 7").
    @State private var pinned: String?
    @State private var opened: RunDay?
    @State private var openedKind: CardioGroup?
    @State private var showsAll = false
    /// Whether iOS would still show Health's sheet, so the page can ask for steps.
    @State private var asksForSteps = false

    var body: some View {
        let light = TrailLight(at: .now)
        let isEmpty = page?.runs.isEmpty == true
        SkyPage(title: title, light: light) { place in
            if let page, !page.runs.isEmpty {
                CardioRackScene(title: title, page: page, place: place, light: light) { openedKind = $0 }
            } else {
                CardioScene(
                    exerciseID: kind?.exerciseID ?? RunExercises.outdoor, title: title, number: nil,
                    note: isEmpty ? emptyNote : nil, place: place, light: light)
            }
        } rest: {
            if let page {
                trends(page)
                if isEmpty { firstTime } else { sections(page) }
            }
        }
        .opensCardio($opened, among: page?.runs ?? [])
        .navigationDestination(item: $openedKind) { CardioScreen(kind: $0) }
        .navigationDestination(isPresented: $showsAll) {
            if let page { CardioWeeksScreen(page: page) }
        }
        // Runs again on the way back from one, which may have been given how hard it was.
        .task { await load() }
    }

    private var title: String { (page?.kind ?? kind)?.title ?? String(localized: "Cardio") }

    /// The switch and what it changes. No switch before there is anything to look back on.
    @ViewBuilder
    private func trends(_ page: CardioPage) -> some View {
        let trend = page.trends[span]
        if let pinned { PinnedNote(text: pinned) }
        if page.trends.values.contains(where: { !$0.charts.isEmpty }) {
            Picker("How far back", selection: $span) {
                ForEach(CardioSpan.allCases) { Text(verbatim: $0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        if asksForSteps { stepsCard }
        if let charts = trend?.charts, !charts.isEmpty { CardioCharts(charts: charts) }
    }

    private var stepsCard: some View {
        EmptyCard(
            systemImage: "shoeprints.fill", title: "See your steps here",
            message: "By day, month and year, from Apple Health. They stay on your iPhone."
        ) {
            CardButton("Allow steps") {
                Task {
                    await stepsAccess?.ask()
                    await load()
                }
            }
        }
    }

    @ViewBuilder
    private func sections(_ page: CardioPage) -> some View {
        if !page.figures.isEmpty { CardioFigures(figures: page.figures) }
        Text("Latest").font(.topsetTitle3).foregroundStyle(Palette.ink)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Space.s2)
        CardioRows(
            days: Array(page.days.prefix(CardioPage.latest)), more: page.more, onMore: { showsAll = true },
            onOpen: { opened = $0 })
        let kinds = typeSize.isAccessibilitySize ? page.kinds : page.others
        if !kinds.isEmpty { CardioGroupRows(kinds: kinds) { openedKind = $0 } }
    }

    private var emptyNote: String {
        kind.map { String(localized: "Your first \($0.noun.one) starts this page") }
            ?? String(localized: "Your cardio shows here")
    }

    /// Before the first: how to do it, or where to start one.
    @ViewBuilder private var firstTime: some View {
        if let kind {
            if LiftGuide.of(kind.exerciseID) != nil { GuideRow(exerciseID: kind.exerciseID).cardSurface() }
        } else {
            Text("Start one from Train, or let the ones your watch saves to Apple Health come in.")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
    }

    private func load() async {
        let all = await RunQuery.loadCardio(from: context.container)
        // A kind's own page is about that kind alone.
        let steps = kind == nil ? await StepDaysFile().load() : [:]
        let fresh = await CardioPage.make(all, steps: steps, kind: kind, unit: RunUnit(.current))
        guard !Task.isCancelled else { return }
        pinned =
            fresh.kind == nil
            ? nil
            : fresh.runs.first.flatMap { Profile(context: context).current()?.pinnedNote(for: $0.exerciseID) }
        page = fresh
        // Last, because Health can take seconds to answer from a cold start and the page needs nothing from it.
        let asks = kind == nil && steps.isEmpty ? await stepsAccess?.needsAsking() ?? false : false
        guard !Task.isCancelled else { return }
        asksForSteps = asks
    }
}
