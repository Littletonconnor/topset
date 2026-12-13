import DesignSystem
import Store
import SwiftUI

/// A superset that isn't open: its lifts' folded lines held together under
/// a "Superset" row with its rest and ⋯. Tap a lift to open the superset;
/// press and hold for that lift's menu. Drag the Superset row to move the
/// whole superset, or drag one lift out of it.
struct SupersetFoldGroup: View {
    let entries: [WorkoutProgress.Entry]
    /// Shared with the open card, so the drawings glide between the two.
    let icons: Namespace.ID
    let menu: SupersetMenu
    let liftMenu: (WorkoutExercise) -> SupersetLiftMenu
    let onOpen: (WorkoutExercise) -> Void
    /// A dragged lift or superset ("lift:…" or "block:…") dropped on a lift here.
    let onDrop: (String, WorkoutExercise) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            ForEach(entries, id: \.exercise.id) { entry in
                ExerciseFoldRow(entry: entry, icons: icons) { onOpen(entry.exercise) }
                    .contextMenu { liftMenu(entry.exercise) }
                    .draggable(LiftDrag.lift(entry.exercise.id))
                    .dropDestination(for: String.self) { items, _ in
                        if let item = items.first { onDrop(item, entry.exercise) }
                    }
            }
        }
        .padding(Space.s2)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.separator, lineWidth: 1)
        }
    }

    private var header: some View {
        HStack(spacing: Space.s1) {
            Text("Superset").font(.topsetLabel).textCase(.uppercase).tracking(0.6).foregroundStyle(Palette.ink2)
            Text(verbatim: "· " + SupersetCard.restLine(entries.map(\.exercise)))
                .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink3).lineLimit(1)
            Spacer(minLength: 0)
            Menu {
                menu
            } label: {
                Image(glyph: "ellipsis")
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: HitTarget.min, height: HitTarget.min)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Options for the superset")
        }
        .padding(.leading, Space.s2)
        .contentShape(.rect)
        .contextMenu { menu }
        .draggable(LiftDrag.block(entries.first?.exercise.id ?? ""))
        .accessibilityAddTraits(.isHeader)
    }
}
