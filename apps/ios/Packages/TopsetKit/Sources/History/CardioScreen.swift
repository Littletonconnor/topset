import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Cardio, laid out as a lift's page is: this week's number in the sky over a
/// bar for each week, then what matters most, then the latest. All of it together adds up in time and leads
/// to each kind; runs, walks, rides and every machine, class or swim have this
/// same page of their own. It loads off the main thread and draws at once.
struct CardioScreen: View {
    /// Where the History tab pushes it.
    struct Route: Hashable {}

    /// Nil for all of it, which is the one kind's page for a lifter with only one.
    var kind: CardioGroup?

    @Environment(\.modelContext) private var context
    /// Nil until loaded.
    @State private var page: CardioPage?
    /// The note pinned to the last one ("Seat 7").
    @State private var pinned: String?
    @State private var opened: RunDay?
    @State private var openedKind: CardioGroup?
    @State private var showsAll = false

    var body: some View {
        let light = TrailLight(at: .now)
        let isEmpty = page?.runs.isEmpty == true
        SkyPage(title: title, light: light) { place in
            CardioSkyScene(
                exerciseID: page?.runs.first?.exerciseID ?? kind?.exerciseID ?? RunExercises.outdoor, sky: page?.sky,
                title: title, emptyNote: isEmpty ? emptyNote : nil, place: place, light: light)
        } rest: {
            if let page {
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

    @ViewBuilder
    private func sections(_ page: CardioPage) -> some View {
        if let pinned { PinnedNote(text: pinned) }
        if !page.kinds.isEmpty { CardioGroupRows(kinds: page.kinds) { openedKind = $0 } }
        if !page.figures.isEmpty { CardioFigures(figures: page.figures) }
        Text(verbatim: page.listTitle).font(.topsetTitle3).foregroundStyle(Palette.ink)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Space.s2)
        CardioRows(
            days: Array(page.days.prefix(page.shown)), more: page.more, onMore: { showsAll = true },
            onOpen: { opened = $0 })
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
        let fresh = await CardioPage.make(all, kind: kind, unit: RunUnit(.current), now: .now)
        guard !Task.isCancelled else { return }
        pinned =
            fresh.kind == nil
            ? nil
            : fresh.runs.first.flatMap { Profile(context: context).current()?.pinnedNote(for: $0.exerciseID) }
        page = fresh
    }
}
