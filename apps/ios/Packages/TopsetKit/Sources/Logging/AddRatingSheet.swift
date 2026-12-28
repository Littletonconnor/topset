import DesignSystem
import Store
import SwiftUI
import Training

/// Rates the sets that went without, one at a time: the lift with the weight
/// that was on it, the set, and a key for each answer. A tap saves the rating
/// and slides the next set in; the last one closes the sheet. Undo goes back
/// to the set before.
struct AddRatingSheet: View {
    /// The sets to go through, as they were when the sheet opened.
    let sets: [WorkoutSet]
    let gym: GymInput
    /// Saves a rating, or takes it back with nil.
    let onRate: (WorkoutSet, Double?) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.effortScale) private var effort
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var index = 0
    /// A key was tapped and the next set is on its way, so a second tap can't rate that one.
    @State private var moving = false
    @State private var taps = 0

    /// Long enough to see the key turn blue.
    static let beat = Duration.milliseconds(220)

    var body: some View {
        NavigationStack {
            ScrollView {
                // One over the other while they pass, so nothing under them moves.
                ZStack(alignment: .top) {
                    if sets.indices.contains(index), !sets[index].isGone {
                        page(sets[index])
                            .id(sets[index].id)
                            .motionTransition(.next)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: effort.ask))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                if index > 0 {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Undo", systemImage: "arrow.uturn.backward", action: undo).disabled(moving)
                    }
                }
            }
        }
        .cue(.lightTap, trigger: taps)
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
    }

    private func page(_ set: WorkoutSet) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            LiftPicture(set: set, gym: gym, isBest: false)
            SideBySide(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: set.exercise?.name ?? "").font(.topsetTitle2).foregroundStyle(Palette.ink)
                        .maxLines(2)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: MissingRatings.place(of: set)).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
            } trailing: {
                Text(verbatim: set.exercise?.columns.figure(of: set.input) ?? "")
                    .numberStyle(.md)
                    .foregroundStyle(Palette.ink)
            }
            .padding(.horizontal, Space.s1)
            RatingKeys(picked: set.rpe, target: set.exercise?.rpeRange) { rate(set, $0) }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    private func rate(_ set: WorkoutSet, _ value: Double) {
        guard !moving else { return }
        moving = true
        taps += 1
        onRate(set, value)
        Task {
            try? await Task.sleep(for: Self.beat)
            guard index + 1 < sets.count else { return dismiss() }
            Motion.animate(.layout) { index += 1 }
            moving = false
        }
    }

    private func undo() {
        guard index > 0 else { return }
        onRate(sets[index - 1], nil)
        Motion.animate(.layout) { index -= 1 }
    }
}
