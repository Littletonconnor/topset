import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One bike, rower, class or swim: whether it is getting better, on one chart,
/// then every one with its speed and heart rate, each leading to its own page.
/// Every way into one lands here; runs and walks have `CardioScreen`. It loads
/// off the main thread and draws at once.
struct CardioKindScreen: View {
    let exerciseID: String
    /// The local day it was opened from, "2026-12-11": the chart starts on that ride.
    var day: String?

    /// Rows before "All 15 rides".
    static let latest = 5

    @Environment(\.modelContext) private var context
    /// Every one, newest first; nil until loaded.
    @State private var runs: [RunSummary]?
    @State private var progress: CardioProgress?
    @State private var period: ExerciseScreen.Period = .year
    /// The range `progress` was worked out for.
    @State private var shown: ExerciseScreen.Period?
    @State private var selected: LiftDots.Dot?
    /// The note pinned to it ("Seat 7"), shown under its name.
    @State private var pinned: String?
    @State private var opened: RunSummary?
    @State private var showsAll = false

    private var noun: SessionNoun { .of(exerciseID) }
    private var title: String { RunningWords().title(exerciseID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                header
                if let progress {
                    chart(progress.chart)
                    Text(verbatim: noun.title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, Space.s2)
                    CardioPieceRows(
                        pieces: Array(progress.pieces.prefix(Self.latest)),
                        more: progress.pieces.count > Self.latest ? noun.all(progress.pieces.count) : nil,
                        onMore: { showsAll = true }, onOpen: { opened = $0 })
                    GuideRow(exerciseID: exerciseID).cardSurface()
                } else if runs?.isEmpty == true {
                    firstTime
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(title, after: 64)
        .scrollEdgeEffectStyle(.hard, for: .top)
        .background(Palette.bg)
        .navigationDestination(item: $opened) { page($0) }
        .navigationDestination(isPresented: $showsAll) {
            CardioPiecesScreen(exerciseID: exerciseID, pieces: progress?.pieces ?? []) { page($0) }
        }
        // Runs again on the way back from a ride, which may have been given how hard it was.
        .task(id: period) { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SceneCard(
                exerciseID, title: Text(verbatim: title), detail: Text(verbatim: subtitle), size: .strip)
            if let pinned {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Image(systemName: "pin").foregroundStyle(Palette.ink3)
                    Text(verbatim: pinned)
                }
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .padding(.top, Space.s1)
            }
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .combine)
    }

    /// "Bike · 15 rides".
    private var subtitle: String {
        let count = runs.flatMap { $0.isEmpty ? nil : noun.count($0.count) }
        return [Catalog.exercise(exerciseID)?.detail, count].compactMap { $0 }.filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    @ViewBuilder
    private func chart(_ chart: CardioProgress.Chart) -> some View {
        switch chart {
        case .dots(let dots):
            LiftDotsCard(
                period: $period, periods: ExerciseScreen.Period.available(since: runs?.last?.startedAt), lift: dots,
                color: CardioExercises.family(exerciseID)?.color ?? Palette.dataCardio, fewest: 2,
                selected: $selected)
        case .weeks(let weeks):
            CardioWeeksCard(weeks: weeks)
        }
    }

    /// Before the first: how to do it, then what doing it starts.
    @ViewBuilder private var firstTime: some View {
        if let guide = LiftGuide.of(exerciseID) { LiftGuideView(guide) }
        Text("Your first \(noun.one) starts this page.").font(.topsetFootnote).foregroundStyle(Palette.ink2)
    }

    private func page(_ run: RunSummary) -> RunScreen {
        RunScreen(run: run, records: CardioPiece.records(heldBy: run, among: runs ?? []))
    }

    private func load() async {
        pinned = Profile(context: context).current()?.pinnedNote(for: exerciseID)
        let loaded = await RunQuery.loadCardio(of: exerciseID, from: context.container)
        // Too new for the range asked for: everything there is.
        let ranges = ExerciseScreen.Period.available(since: loaded.last?.startedAt)
        let asked = ranges.contains(period) ? period : .all
        let fresh = await CardioProgress.make(loaded, exerciseID: exerciseID, since: asked.start())
        // Cancelled when the range changes again, so a slow one never lands late.
        guard !Task.isCancelled else { return }
        if shown == nil, let day, case .dots(let dots) = fresh.chart {
            selected = dots.dots.last { LocalDate.string(for: $0.date) == day }
        } else if shown != asked {
            selected = nil
        }
        runs = loaded
        progress = loaded.isEmpty ? nil : fresh
        shown = asked
        period = asked
    }
}
