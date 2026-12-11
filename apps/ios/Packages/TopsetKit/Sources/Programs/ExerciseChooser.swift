import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercises to a day (several at once) or pick one to swap in. Recent
/// exercises and close matches come first; the catalog is searchable by name
/// or alias.
struct ExerciseChooser: View {
    enum Mode {
        case add
        case swap(replacing: Prescription)
    }

    let mode: Mode
    let suggestions: [CatalogExercise]
    let onPick: ([CatalogExercise]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(ExerciseStatsQuery.recent(limit: 200)) private var stats: [ExerciseStats]
    @State private var query = ""
    @State private var picked: [CatalogExercise] = []

    /// Logging is weight and reps for now, so timed and distance work waits.
    private static let plannable: [CatalogExercise] = {
        let kinds: Set<Tracking> = [.weightReps, .reps, .assistedReps]
        return Catalog.all.filter { kinds.contains($0.tracking) }
    }()

    var body: some View {
        NavigationStack {
            exerciseList
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .searchable(
                    text: $query, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(verbatim: "Search \(Self.plannable.count) exercises")
                )
                .navigationTitle(isAdding ? "Add exercise" : "Swap exercise")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
                .safeAreaBar(edge: .bottom) {
                    if isAdding, !picked.isEmpty {
                        PrimaryButton(
                            picked.count == 1 ? "Add 1 exercise" : "Add \(picked.count) exercises", detail: nil
                        ) {
                            onPick(picked)
                            dismiss()
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.bottom, Space.s2)
                    }
                }
                .sensoryFeedback(.selection, trigger: picked.count)
        }
    }

    private var exerciseList: some View {
        List {
            if case .swap(let replacing) = mode, query.isEmpty {
                Section("Replacing") {
                    SlotRow(prescription: replacing).listRowBackground(Palette.surface1)
                }
            }
            if query.isEmpty, !suggestions.isEmpty {
                Section("Works the same muscles") { ForEach(suggestions) { row($0) } }
            }
            if query.isEmpty, !recent.isEmpty {
                Section("Recent") { ForEach(recent) { row($0) } }
            }
            Section(query.isEmpty ? "All exercises" : "Results") {
                ForEach(Catalog.search(query, in: Self.plannable)) { row($0) }
            }
            Section {
                EmptyView()
            } footer: {
                Text("Custom exercises are coming. For now, pick the closest one.")
            }
        }
    }

    private var isAdding: Bool {
        if case .add = mode { true } else { false }
    }

    private var lastByID: [String: ExerciseStats] {
        Dictionary(stats.map { ($0.exerciseID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var recent: [CatalogExercise] {
        stats.prefix(8).compactMap { Catalog.exercise($0.exerciseID) }
    }

    private func row(_ exercise: CatalogExercise) -> some View {
        let chosen = picked.contains(exercise)
        return Button {
            if isAdding {
                if chosen { picked.removeAll { $0 == exercise } } else { picked.append(exercise) }
            } else {
                onPick([exercise])
                dismiss()
            }
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail(exercise)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                if chosen {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accentText)
                }
            }
        }
        .listRowBackground(Palette.surface1)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    /// "Chest · Barbell · 185 × 8, 8, 8", or "Never done".
    private func detail(_ exercise: CatalogExercise) -> String {
        let last = lastByID[exercise.id].flatMap { Prefill.lastTimeText($0.lastSets) } ?? "Never done"
        return [exercise.detail, last].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
