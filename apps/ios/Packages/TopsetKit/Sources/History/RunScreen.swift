import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One run, ride, class or other cardio: how far in the sky, with a flag for every
/// mile that was timed or the lifter doing it, the records it still holds, then how fast, the
/// heart rate, the climb and how hard it was, which can still be said here. Under them a map of the
/// way it went when there is a route, and who the lifter ran it with.
struct RunScreen: View {
    let run: RunSummary
    /// Its number, flags and rows, worked out as the page is opened.
    private let sky: CardioSky
    private let figures: [CardioFigure]
    /// The records it still holds.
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
        self.run = run
        sky = CardioSky(run, unit: unit, now: .now)
        figures = CardioFigure.of(run, unit: unit)
        records = CardioRecord.held(by: run, among: all, unit: unit)
    }

    var body: some View {
        let light = TrailLight(at: run.startedAt)
        SkyPage(title: sky.title, light: light) { place in
            if sky.miles.isEmpty {
                CardioScene(
                    exerciseID: run.exerciseID, title: sky.title, number: sky.number, unit: sky.unit, note: sky.note,
                    place: place, light: light)
            } else {
                CardioSkyScene(exerciseID: run.exerciseID, sky: sky, place: place, light: light)
            }
        } rest: {
            if !records.isEmpty { CardioRecordRows(records: records) }
            CardioFigures(figures: figures) { howHard }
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
