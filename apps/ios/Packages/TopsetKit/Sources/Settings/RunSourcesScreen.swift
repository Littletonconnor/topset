import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// You › Runs from your apps: record with Strava, Garmin, Nike Run Club or
/// Apple Watch and the run counts here, in History, the trail and races,
/// through Apple Health and without opening Topset. Each app that has sent
/// one has a switch; the others say the one setting to turn on.
struct RunSourcesScreen: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @State private var skipped = RunSources.skipped()
    @State private var sources: [String] = []
    @State private var recent: [RecentRun] = []
    @State private var needsAsking = false

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "outdoor-run",
                    title: recent.first.map { Text(verbatim: $0.title) } ?? Text("Every run counts"),
                    detail: recent.first.map { Text(verbatim: $0.detail) }
                        ?? Text("Runs you record anywhere count here.")))
            if needsAsking {
                Section {
                    Button("Allow Apple Health") {
                        Task {
                            await permissions.requestHealth()
                            needsAsking = await permissions.healthNeedsAsking()
                        }
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.accentText)
                } footer: {
                    Text("Your apps' runs reach Topset through Apple Health.")
                }
            }
            if !sources.isEmpty {
                Section(label: "Bringing in") {
                    ForEach(sources, id: \.self) { source in
                        Toggle(isOn: binding(source)) {
                            SettingsLabel(LocalizedStringKey(source), symbol: "figure.run")
                        }
                    }
                }
            }
            Section {
                ForEach(RunApp.all.filter { app in !sources.contains { $0.contains(app.match) } }) { app in
                    SettingsLabel(app.name, detail: app.setting, symbol: app.symbol)
                }
            } header: {
                SectionLabel(sources.isEmpty ? "Add an app" : "Add another app")
            } footer: {
                Text("They count in History and move you up the trail with friends.")
            }
            if !recent.isEmpty { lastIn }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Runs from your apps")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            needsAsking = await permissions.healthNeedsAsking()
            let runs = (RunQuery.runs(in: context) + RunQuery.runs(in: context, walks: true))
                .filter { $0.source != nil }
                .sorted { $0.startedAt > $1.startedAt }
            sources = Set(runs.compactMap(\.source)).sorted()
            recent = runs.prefix(3).map(recentRun)
        }
    }

    /// The last three runs that came in, with the app that recorded them.
    private var lastIn: some View {
        Section(label: "Last brought in") {
            ForEach(recent) { run in
                LabeledContent {
                    Text(verbatim: run.pace).monospacedDigit().foregroundStyle(Palette.ink2)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: run.title).foregroundStyle(Palette.ink)
                        Text(verbatim: run.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
    }

    /// Formatted once when the page opens, not on every render.
    private func recentRun(_ run: RunSummary) -> RecentRun {
        let unit = RunUnit(.current)
        let value = String(format: "%.2f", DistanceUnit.long.value(ofMetres: run.metres))
        let paceUnit = unit == .mi ? "/mi" : "/km"
        return RecentRun(
            id: run.workoutID,
            title: "\(run.name) · \(value) \(unit == .mi ? "mi" : "km")",
            detail: "\(run.startedAt.formatted(.relative(presentation: .named))) · \(run.source ?? "")",
            pace: run.pace(unit).map { "\(timeText($0)) \(paceUnit)" } ?? "")
    }

    private func binding(_ source: String) -> Binding<Bool> {
        Binding(
            get: { !skipped.contains(source) },
            set: { on in
                RunSources.set(source, on: on)
                skipped = RunSources.skipped()
            })
    }
}

/// One row of Last brought in, its words already formatted.
private struct RecentRun: Identifiable {
    let id: String
    let title: String
    let detail: String
    let pace: String
}

/// A running app that saves to Apple Health, and the one setting that turns it on.
private struct RunApp: Identifiable {
    let name: LocalizedStringKey
    /// Part of the name Health gives its runs.
    let match: String
    let setting: LocalizedStringKey
    let symbol: String
    var id: String { match }

    static let all = [
        RunApp(name: "Apple Watch", match: "Apple Watch", setting: "Comes in on its own", symbol: "applewatch"),
        RunApp(
            name: "Strava", match: "Strava",
            setting: "In Strava: You › Settings › Applications, Services, and Devices › Health › Connect",
            symbol: "figure.run"),
        RunApp(
            name: "Garmin Connect", match: "Garmin",
            setting: "In Garmin Connect: More › Settings › Connected apps › Apple Health", symbol: "figure.run"),
        RunApp(
            name: "Nike Run Club", match: "Nike", setting: "In Nike Run Club: Settings › Apple Health",
            symbol: "figure.run"),
        RunApp(
            name: "Runna, Coros and others", match: "\u{0}",
            setting: "Turn on saving workouts to Apple Health in the app", symbol: "figure.run"),
    ]
}
