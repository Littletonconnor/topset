import DesignSystem
import Store
import SwiftUI

/// The last page: every exercise with how far along it is. Tap one to jump
/// to its page; add another; the dock finishes the workout.
struct WorkoutOverviewPage: View {
    let entries: [WorkoutProgress.Entry]
    let onOpen: (String) -> Void
    let onAdd: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                Text("All exercises").font(.topsetTitle1).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(entries, id: \.exercise.id) { entry in
                        if entry.exercise.id != entries.first?.exercise.id { Divider().padding(.leading, 76) }
                        row(entry)
                    }
                }
                .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
                SecondaryButton("Add an exercise", systemImage: "plus", action: onAdd)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s8)
        }
        .scrollIndicators(.hidden)
    }

    private func row(_ entry: WorkoutProgress.Entry) -> some View {
        Button {
            onOpen(entry.exercise.id)
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(entry.exercise.exerciseID, size: 48, style: entry.isDone ? .tile : .current)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: "\(entry.loggedCount) of \(entry.sets.count) sets")
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                if entry.isDone {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Palette.onAccent, Palette.accent)
                        .accessibilityLabel("Done")
                } else {
                    Chevron()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
