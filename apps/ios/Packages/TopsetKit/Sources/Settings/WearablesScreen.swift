import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// You › Wearables: how a watch, band or ring reaches Topset through Apple
/// Health, and the steps for the one the lifter wears. Once its cardio has
/// come in, the last workout leads and each one has a switch.
struct WearablesScreen: View {
    let permissions: SystemPermissions

    @Environment(\.modelContext) private var context
    @State private var skipped = RunSources.skipped()
    @State private var sources: [String] = []
    @State private var last: LastIn?
    @State private var isConnecting = false

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    last?.exerciseID ?? "outdoor-run",
                    title: last.map { Text(verbatim: $0.title) } ?? Text("Wear it and it counts"),
                    detail: last.map { Text(verbatim: $0.detail) } ?? Text("Cardio, heart rate and sleep")))
            if sources.isEmpty { howItConnects } else { connected }
            Section(label: "Settings") {
                if !sources.isEmpty {
                    Button(action: connect) { SettingsLabel("Connect another", symbol: "plus") }
                }
                NavigationLink(value: SettingsPage.health) { SettingsLabel("Health access", symbol: "heart") }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Wearables")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isConnecting) { ConnectWearableSheet() }
        .task {
            let cardio = RunQuery.cardio(in: context).filter { $0.source != nil }
            sources = Set(cardio.compactMap(\.source)).union(skipped).sorted()
            last = cardio.first.map(LastIn.init)
        }
    }

    private var howItConnects: some View {
        Section {
            VStack(spacing: Space.s4) {
                WearableFlow()
                CardButton("Connect a wearable", action: connect)
            }
            .padding(.vertical, Space.s2)
        }
    }

    private var connected: some View {
        Section(label: "Connected") {
            ForEach(sources, id: \.self) { source in
                Toggle(isOn: binding(source)) { Text(verbatim: source).foregroundStyle(Palette.ink) }
            }
        } footer: {
            Text("Turn one off to leave its workouts out of Topset.")
        }
    }

    /// Topset asks for Health first if it never has: the steps lead nowhere without it.
    private func connect() {
        Task {
            if await permissions.healthNeedsAsking() { await permissions.requestHealth() }
            isConnecting = true
        }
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

/// The last workout a wearable brought in, its words formatted once.
struct LastIn {
    let exerciseID: String
    let title: String
    let detail: String

    init(_ run: RunSummary) {
        let isMiles = RunUnit(.current) == .mi
        // A class has only its time.
        let isMeasured = run.metres > 0 && (run.isOnFoot || run.scale == .long)
        let distance = String(format: "%.2f", DistanceUnit.long.value(ofMetres: run.metres))
        let size = isMeasured ? "\(distance) \(isMiles ? "mi" : "km")" : timeText(run.seconds ?? 0)
        exerciseID = run.exerciseID
        title = "\(run.name) · \(size)"
        detail = "\(run.startedAt.formatted(.relative(presentation: .named))) · \(run.source ?? "")"
    }
}
