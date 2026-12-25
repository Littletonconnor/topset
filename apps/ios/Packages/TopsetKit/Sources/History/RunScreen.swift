import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One run, class or other cardio, read as it was when it finished: time largest, then
/// distance, then mile (or km) time, speed, heart rate, steps and climb small.
/// Under it, a map of the way it went when there is a route, the records it still holds, each split when it brought them, then
/// who the lifter ran it with. Anything but a run or a walk has how hard it was,
/// which can still be said here, and the time in each heart rate zone. One from Apple Health names the app that recorded it.
/// Opened from a week or a day, a ride leads on to every ride of its kind.
struct RunScreen: View {
    let run: RunSummary
    /// The records it still holds; empty for most.
    let records: [RunsAndWalksPage.Record]
    /// How many rides, classes or swims of its kind there are, for the row that leads to them; nil leaves it out.
    var total: Int?
    @Environment(\.modelContext) private var context
    /// How hard it was, a `CardioEffort`'s raw value.
    @State private var effort: String?
    @State private var showsAll = false
    /// The way it went; nil for a treadmill or a class, and until it is read.
    @State private var route: RouteOnMap?
    @Environment(\.recordedRoute) private var recorded
    private let words = RunningWords()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                SceneCard(
                    run.exerciseID, title: Text(verbatim: words.title(run.exerciseID)),
                    detail: Text(verbatim: subtitle), light: TrailLight(at: run.startedAt))
                figures
                if let route { RouteMapCard(lines: route.lines, region: route.region) }
                if !records.isEmpty {
                    HighlightRows(records.map { .init(title: $0.title, detail: $0.value, isRecord: true) })
                }
                if !run.isOnFoot {
                    Card {
                        PillChoice(
                            "How hard was it?",
                            options: CardioEffort.allCases.map { .init(id: $0.rawValue, title: $0.title) },
                            selected: effort, onPick: keep)
                    }
                    if !zones.isEmpty { ZoneBars(zones) }
                }
                if !run.splits.isEmpty { SplitBars(splits) }
                if run.isOnFoot, !run.isWalk { RanWithCard(run: run) }
                if let total, total > 1 {
                    AllRow(label: SessionNoun.of(run.exerciseID).all(total)) { showsAll = true }.cardSurface()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(words.title(run.exerciseID), after: 48)
        .background(Palette.bg)
        .navigationDestination(isPresented: $showsAll) { CardioKindScreen(exerciseID: run.exerciseID) }
        // The list behind can still hold it as it was before an answer given here.
        .onAppear { effort = RunQuery.effort(of: run, in: context) }
        .task { await loadRoute() }
    }

    /// The route Topset tracked, or else the one a watch or another app recorded.
    private func loadRoute() async {
        guard route == nil else { return }
        var found = await RunRouteFiles().load(workoutID: run.workoutID, exerciseID: run.exerciseID)
        if found == nil { found = await recorded?.read(run) }
        route = found.map(RouteOnMap.init)
    }

    private func keep(_ answer: String?) {
        let log = WorkoutLog(context: context)
        guard let workout = log.workout(run.workoutID) else { return }
        effort = answer
        log.setEffort(answer.flatMap(CardioEffort.init(rawValue:)), on: workout, exerciseID: run.exerciseID)
    }

    private var zones: [ZoneBars.Row] {
        HeartZones.bars(run.detail?.zoneSeconds ?? []).map {
            ZoneBars.Row(zone: $0.zone, share: $0.share, time: $0.text)
        }
    }

    private var subtitle: String {
        let day = run.startedAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
        guard let source = run.source else { return day }
        return "\(day) · \(source)"
    }

    private var figures: some View {
        let distance = RunFigure.distance(run.metres, exerciseID: run.exerciseID)
        return RunFiguresCard(
            time: run.seconds.map(timeText), distance: distance?.value, unit: distance?.unit ?? "",
            figures: RunFigure.all(
                .init(exerciseID: run.exerciseID, metres: run.metres, seconds: run.seconds, detail: run.detail),
                unit: words.unit
            )
            .map { RunCardFigure(label: $0.label, value: $0.value, unit: $0.unit, isHeart: $0.isHeart) })
    }

    /// Whether its fastest mile or km is still the lifter's best.
    private var holdsFastestSplit: Bool { records.contains(where: \.isSplit) }

    private var splits: [SplitBars.Row] {
        let splits = run.splits
        let bars = RunSplitBar.bars(splits.map(\.split), unit: words.unit)
        return zip(splits, bars).enumerated().map { index, row in
            SplitBars.Row(
                label: words.splitLabel(index, row.0.split), share: row.1.share,
                isBest: row.1.isFastest && holdsFastestSplit,
                time: timeText(row.0.split.seconds), heartRate: row.0.bpm.map { "\($0) bpm" })
        }
    }
}
