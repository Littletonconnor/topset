import DesignSystem
import Store
import SwiftUI

/// Lifts with a check on the ones in the lifter's gym: a tap takes one out or
/// adds it back. A search shows how many it found, with one tap for all of them.
struct GymLiftsSection: View {
    private let exercises: [CatalogExercise]
    private let lifts: GymLifts
    private let isSearch: Bool
    private let onChange: (GymLifts) -> Void

    init(
        _ exercises: [CatalogExercise], lifts: GymLifts, isSearch: Bool, onChange: @escaping (GymLifts) -> Void
    ) {
        self.exercises = exercises
        self.lifts = lifts
        self.isSearch = isSearch
        self.onChange = onChange
    }

    var body: some View {
        Section {
            ForEach(exercises) { row($0) }
        } header: {
            if isSearch, !exercises.isEmpty {
                HStack {
                    Text("^[\(exercises.count) exercise](inflect: true)")
                        .font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .textCase(nil)
                    Spacer()
                    Self.allButton(exercises, lifts: lifts, onChange: onChange).buttonStyle(.pill)
                }
            }
        } footer: {
            if isSearch, exercises.isEmpty { Text("Check the spelling, or try fewer words.") }
        }
    }

    /// "Remove all", or "Add all back" once every one is out.
    static func allButton(
        _ exercises: [CatalogExercise], lifts: GymLifts, onChange: @escaping (GymLifts) -> Void
    ) -> some View {
        let isOut = !exercises.contains { lifts.has($0.id) }
        return Button(isOut ? "Add all back" : "Remove all") {
            onChange(Self.changed(lifts, all: exercises, adding: isOut))
        }
    }

    static func changed(_ lifts: GymLifts, all exercises: [CatalogExercise], adding: Bool) -> GymLifts {
        var lifts = lifts
        let ids = Set(exercises.map(\.id))
        if adding { lifts.add(ids) } else { lifts.remove(ids) }
        return lifts
    }

    private func row(_ exercise: CatalogExercise) -> some View {
        let isIn = lifts.has(exercise.id)
        return Button {
            onChange(Self.changed(lifts, all: [exercise], adding: !isIn))
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.id, size: 40).opacity(isIn ? 1 : 0.4)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: exercise.name)
                        .font(.topsetHeadline).foregroundStyle(isIn ? Palette.ink : Palette.ink2)
                    DottedText(verbatim: exercise.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark")
                    .fontWeight(.bold)
                    .foregroundStyle(Palette.accentText)
                    .opacity(isIn ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowBackground(Palette.surface1)
        .accessibilityAddTraits(isIn ? .isSelected : [])
    }
}
