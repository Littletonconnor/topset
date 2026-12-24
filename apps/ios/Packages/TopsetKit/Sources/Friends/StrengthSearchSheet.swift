import DesignSystem
import Store
import SwiftUI

/// Search for the Strength screen: the last few lifts first, then the
/// lifter's own by muscle, so hundreds of them stay a tap or two away. Typing
/// looks through theirs, then the whole catalog.
struct StrengthSearchSheet: View {
    /// Every lift they have logged, the last one first.
    let own: [OwnStrength.Lift]
    let details: LifterDetails
    let onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    /// Worked out once per change to the search, not on every redraw.
    @State private var results = StrengthSearch.Results()

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty { browse } else { found }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .searchable(text: $query, prompt: "Search exercises")
            .onChange(of: query) { _, text in results = StrengthSearch.results(text, own: own) }
            .navigationTitle("Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: MuscleFilter.self) { muscle in
                List(StrengthSearch.lifts(own, under: muscle)) { row($0) }
                    .scrollContentBackground(.hidden)
                    .background(Palette.bg)
                    .navigationTitle(Text(verbatim: muscle.title))
                    .navigationBarTitleDisplayMode(.inline)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                // Search sits at the bottom, under the thumb, as in iOS 26's own apps.
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
        }
    }

    @ViewBuilder
    private var browse: some View {
        if own.isEmpty {
            Section {
                ForEach(StrengthSearch.withLevels) { row($0) }
            } header: {
                SectionLabel("Lifts with levels")
            }
        } else {
            Section {
                ForEach(own.prefix(StrengthSearch.lately)) { row($0) }
            } header: {
                SectionLabel("Lately")
            }
        }
        if own.count > StrengthSearch.lately {
            Section {
                ForEach(StrengthSearch.muscles(own), id: \.muscle) { group in
                    NavigationLink(value: group.muscle) {
                        LabeledContent(group.muscle.title) { Text(verbatim: "\(group.count)").monospacedDigit() }
                    }
                    .listRowBackground(Palette.surface1)
                }
            } header: {
                SectionLabel("All \(own.count) of yours")
            }
        }
    }

    @ViewBuilder
    private var found: some View {
        if !results.own.isEmpty {
            Section {
                ForEach(results.own) { row($0) }
            } header: {
                SectionLabel("Yours")
            }
        }
        if !results.more.isEmpty {
            Section {
                ForEach(results.more) { row($0) }
            } header: {
                SectionLabel("More")
            }
        }
        if results.own.isEmpty, results.more.isEmpty {
            Text("Nothing matches “\(query)”").foregroundStyle(Palette.ink2).listRowBackground(Color.clear)
        }
    }

    private func row(_ lift: OwnStrength.Lift) -> some View {
        row(lift.id, figure: StrengthText.figure(lift, details: details))
    }

    private func row(_ exercise: CatalogExercise) -> some View { row(exercise.id, figure: nil) }

    private func row(_ id: String, figure: String?) -> some View {
        Button {
            onPick(id)
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(id, size: 40)
                SideBySide {
                    Text(verbatim: Catalog.name(id)).font(.topsetBody).foregroundStyle(Palette.ink).maxLines(2)
                } trailing: {
                    if let figure {
                        Text(verbatim: figure).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }
}
