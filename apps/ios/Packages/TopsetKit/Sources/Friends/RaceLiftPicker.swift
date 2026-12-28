import DesignSystem
import Store
import SwiftUI

/// Which lift Raise the bar is on: the ones everyone in it trains, then the
/// lifter's own, then every other, with a search over them all.
struct RaceLiftPicker: View {
    let lifts: RaceLifts
    let isGroup: Bool
    @Binding var picked: String?

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    /// Matches for the query, worked out once per keystroke rather than in `body`.
    @State private var results: [CatalogExercise] = []

    var body: some View {
        List {
            if query.isEmpty {
                if !lifts.shared.isEmpty {
                    Section(isGroup ? "Lifts you all train" : "Lifts you both train") {
                        ForEach(lifts.shared) { row($0.id, detail: $0.line) }
                    }
                }
                if !lifts.yours.isEmpty {
                    Section(lifts.shared.isEmpty ? "Your lifts" : "Your other lifts") {
                        ForEach(lifts.yours, id: \.self) { row($0) }
                    }
                }
                Section(lifts.shared.isEmpty && lifts.yours.isEmpty ? "All lifts" : "All other lifts") {
                    ForEach(lifts.others) { row($0.id, detail: $0.detail) }
                }
            } else {
                Section("Results") {
                    ForEach(results) { row($0.id, detail: $0.detail) }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .searchable(text: $query, prompt: "Search lifts")
        .toolbar {
            // Under the thumb, as where a workout adds an exercise.
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
        }
        .onChange(of: query) { _, typed in results = Catalog.search(typed, in: RaceLifts.all) }
        .navigationTitle("Pick a lift")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ id: String, detail: String? = nil) -> some View {
        Button {
            picked = id
            dismiss()
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.name(id)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let detail, !detail.isEmpty {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Spacer(minLength: Space.s2)
                if id == picked {
                    Image(systemName: "checkmark").foregroundStyle(Palette.accentText).accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(id == picked ? .isSelected : [])
        .listRowBackground(Palette.surface1)
    }
}
