import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One finished workout, as logged: figures, every exercise's sets as chips,
/// and the note. Deleting sits in the More menu, behind a confirmation.
struct WorkoutDetailScreen: View {
    let workout: Workout

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false

    var body: some View {
        let figures = WorkoutQuery.figures(of: workout)
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    SectionLabel(
                        verbatim: workout.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide)),
                        accent: true
                    )
                    Text(verbatim: workout.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                }
                HStack(spacing: Space.s2) {
                    StatTile("Time", value: FigureText.duration(figures.durationSeconds))
                    StatTile("Sets", value: figures.workingSets.formatted())
                    StatTile("Tonnage", value: FigureText.tonnage(figures.tonnageLb), unit: "lb")
                }
                exercises
                if let note = workout.note {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        SectionLabel("Note")
                        Card { Text(verbatim: note).font(.topsetBody).foregroundStyle(Palette.ink) }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu("More", systemImage: "ellipsis") {
                Button("Delete workout", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            }
        }
        .confirmationDialog("Delete this workout?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete workout", role: .destructive) {
                dismiss()
                WorkoutLog(context: context).delete(workout)
            }
        } message: {
            Text("Its sets leave your history and your AI's record. This can't be undone.")
        }
    }

    private var exercises: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Exercises")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(workout.orderedExercises) { exercise in
                    NavigationLink(value: ExerciseScreen.Route(exercise.exerciseID)) {
                        ExerciseRecord(exercise: exercise).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    if exercise.id != workout.orderedExercises.last?.id { Divider() }
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
        }
    }
}

/// An exercise's logged sets as chips, "185 × 7 @ 8", warm-ups first and
/// marked W, with the session's best estimated one-rep max.
private struct ExerciseRecord: View {
    let exercise: WorkoutExercise

    var body: some View {
        let sets = exercise.orderedSets.filter(\.isLogged).map(\.input)
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.exerciseID, size: 36)
                Text(verbatim: exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                if let e1rm = best(sets) {
                    Text(verbatim: "e1RM \(poundsText(e1rm))")
                        .font(.topsetFootnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            FlowLayout(spacing: Space.s1) {
                ForEach(Array(sets.enumerated()), id: \.offset) { _, set in
                    Text(verbatim: (set.type == .warmup ? "W " : "") + PersonalBest.setText(set))
                        .font(.topsetFootnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(set.type == .warmup ? Palette.ink2 : Palette.ink)
                        .padding(.horizontal, Space.s2)
                        .padding(.vertical, Space.s1)
                        .background(Palette.fillControl, in: .capsule)
                }
            }
        }
        .padding(Space.s4)
        .accessibilityElement(children: .combine)
    }

    private func best(_ sets: [SetInput]) -> Double? {
        let traits = Catalog.exercise(exercise.exerciseID)?.traits
        return E1RM.best(
            sets.filter { $0.type != .warmup },
            tracking: traits?.tracking ?? .weightReps,
            loadingType: traits?.loadingType ?? .barbell
        )?.e1rmLb
    }
}
