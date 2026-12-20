import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// You › Apple Health › Runs from your apps: each app that has saved a run,
/// walk or hike to Health (Strava, Garmin, Apple Watch) with a switch. Its
/// runs come in by themselves, count in running clubs and challenges, and
/// show "from Strava". Hidden until one has come in.
struct RunSourcesSection: View {
    @Query(filter: #Predicate<Workout> { $0.healthSource != nil }) private var imported: [Workout]
    @State private var skipped = RunSources.skipped()

    var body: some View {
        let sources = Set(imported.compactMap(\.healthSource)).sorted()
        if !sources.isEmpty {
            Section {
                ForEach(sources, id: \.self) { source in
                    Toggle(isOn: binding(source)) {
                        SettingsLabel(LocalizedStringKey(source), symbol: "figure.run")
                    }
                }
            } header: {
                Text("Runs from your apps")
            } footer: {
                Text("New runs, walks and hikes they save to Health come in by themselves and count in running clubs.")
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
