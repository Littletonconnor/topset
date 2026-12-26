import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One run, ride, class or other cardio: how far in the sky, over a bar for every
/// mile that was timed, then how fast, the heart rate, the climb and how hard it was, which can
/// still be said here. Under them a map of the way it went when there is a
/// route, the records a run still holds, and who the lifter ran it with.
struct RunScreen: View {
    let run: RunSummary
    /// Its number, bars and rows, worked out as the page is opened.
    private let sky: CardioSky
    private let figures: [CardioFigure]
    /// The records it still holds, for a run or walk; a ride's is on the ground.
    private let records: [CardioRecord]

    @Environment(\.modelContext) private var context
    /// How hard it was, a `CardioEffort`'s raw value.
    @State private var effort: String?
    /// The way it went; nil for a treadmill or a class, and until it is read.
    @State private var route: RouteOnMap?
    @Environment(\.recordedRoute) private var recorded

    /// - Parameter all: every piece of cardio, newest first, for the records it still holds.
    init(run: RunSummary, among all: [RunSummary]) {
        let unit = RunUnit(.current)
        let held = CardioRecord.held(by: run, among: all, unit: unit)
        self.run = run
        sky = CardioSky(run, records: held, unit: unit, now: .now)
        figures = CardioFigure.of(run, unit: unit)
        records = run.isOnFoot ? held : []
    }

    var body: some View {
        let light = TrailLight(at: run.startedAt)
        SkyPage(title: sky.title, light: light) { place in
            CardioSkyScene(exerciseID: run.exerciseID, sky: sky, place: place, light: light)
        } rest: {
            CardioFigures(figures: figures) { howHard }
            if !records.isEmpty {
                HighlightRows(records.map { .init(title: $0.title, detail: $0.value, isRecord: true) })
            }
            if let route { RouteMapCard(lines: route.lines, region: route.region) }
            if run.isOnFoot, !run.isWalk { RanWithCard(run: run) }
        }
        // The list behind can still hold it as it was before an answer given here.
        .onAppear { effort = RunQuery.effort(of: run, in: context) }
        .task { await loadRoute() }
    }

    private var howHard: some View {
        Menu {
            Picker(
                "How hard",
                selection: Binding {
                    effort
                } set: {
                    keep($0)
                }
            ) {
                ForEach(CardioEffort.allCases) { Text(verbatim: $0.title).tag(String?.some($0.rawValue)) }
                Text("Not sure").tag(String?.none)
            }
        } label: {
            CardioFigureRow(title: String(localized: "How hard")) {
                HStack(spacing: Space.s2) {
                    if let answer = effort.flatMap(CardioEffort.init(rawValue:)) {
                        Text(verbatim: answer.title).foregroundStyle(Palette.ink)
                    } else {
                        Text("Add").foregroundStyle(.tint)
                    }
                    Image(systemName: "chevron.up.chevron.down").imageScale(.small).foregroundStyle(Palette.ink3)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
}
