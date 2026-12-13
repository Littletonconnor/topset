import DesignSystem
import Store
import SwiftUI
import Training

/// A superset's lift while the superset is folded: one line. Done lifts show
/// what you did, the lift in progress shows the set you're on, the rest show
/// their target and last time. Tap to open the superset; press and hold for
/// the lift's menu. A lift on its own folds inside its `ExerciseCard`.
struct ExerciseFoldRow: View {
    let entry: WorkoutProgress.Entry
    /// Shared with the open superset's lift lines, so each drawing glides
    /// to its place there instead of jumping.
    let icons: Namespace.ID
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(entry.exercise.exerciseID, size: 36)
                    .matchedGeometryEffect(id: entry.exercise.id, in: icons)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.exercise.name)
                        .font(.topsetHeadline)
                        .foregroundStyle(entry.isDone ? Palette.ink2 : Palette.ink)
                        .lineLimit(1)
                    Text(verbatim: Self.detail(of: entry))
                        .font(.topsetFootnote).monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                }
                Spacer(minLength: Space.s2)
                if entry.isDone {
                    Image(glyph: "checkmark")
                        .font(.footnote.weight(.heavy))
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: 32, height: 32)
                        .background(Palette.accent, in: .rect(cornerRadius: Radius.xs))
                        .accessibilityLabel("Done")
                } else {
                    Image(glyph: "chevron.down")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.ink3)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, Space.s3)
            .padding(.vertical, Space.s3)
            .frame(minHeight: 60)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the exercise")
    }

    /// "230 × 5 · 5 · 5", "Set 2 of 3 · 190 × 10", or "3 × 8–10 · last 185 × 10".
    static func detail(of entry: WorkoutProgress.Entry) -> String {
        let logged = entry.sets.filter(\.isLogged).map(\.input)
        if entry.isDone { return ExerciseReadout.line(logged) ?? entry.exercise.planText }
        if let next = entry.next, entry.loggedCount > 0 {
            let working = entry.sets.filter { $0.type != .warmup }
            let index = working.firstIndex { $0.id == next.id }
            let label = ExerciseReadout.cardLabel(index: index, of: working.count)
            return "\(label) · \(WorkoutProgress.figure(of: next))"
        }
        let last = entry.exercise.lastTime.map { " · last \($0)" } ?? ""
        return entry.exercise.planText + last
    }
}
