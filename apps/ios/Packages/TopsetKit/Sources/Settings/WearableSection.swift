import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// How a watch, band or ring reaches Topset, on You › Health and wearables: the way in for the first one, and
/// once its cardio has come in, a switch for each.
struct WearableSection: View {
    /// Everything that has sent cardio, by name.
    let sources: [String]
    let onConnect: () -> Void

    @State private var skipped = RunSources.skipped()

    var body: some View {
        if sources.isEmpty {
            Section {
                VStack(spacing: Space.s4) {
                    WearableFlow()
                    CardButton("Connect a wearable", action: onConnect)
                }
                .padding(.vertical, Space.s2)
            }
        } else {
            Section(label: "Connected") {
                ForEach(sources, id: \.self) { source in
                    Toggle(isOn: binding(source)) { Text(verbatim: source).foregroundStyle(Palette.ink) }
                }
                Button(action: onConnect) { SettingsLabel("Connect another", symbol: "plus") }
            } footer: {
                Text("Turn one off to leave its workouts out of Topset.")
            }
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
