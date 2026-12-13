import DesignSystem
import Store
import SwiftUI

/// The row of lifts across the top of the live workout: one tile per lift or
/// superset, its drawing over a tick for every set, blue once logged. The
/// lift on screen has a blue ring, a finished one a check. Tap a tile to go
/// to that lift, + to add one; drag a tile onto another to move it there.
struct LiftStrip: View {
    let rows: [ExerciseRow]
    /// The first lift of the row on screen.
    let selected: WorkoutExercise.ID?
    let onSelect: (ExerciseRow) -> Void
    let onAdd: () -> Void
    let onDrop: (_ items: [String], _ before: WorkoutExercise?) -> Void

    static let tile: CGFloat = 52

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Space.s2) {
                    ForEach(rows) { row in
                        LiftTile(row: row, isSelected: row.id == selected) { onSelect(row) }
                            .id(row.id)
                            .draggable(LiftDrag.block(row.id))
                            .dropDestination(for: String.self) { items, _ in
                                onDrop(items, row.entries.first?.exercise)
                                return true
                            }
                    }
                    addTile
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s1)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selected) { _, id in
                guard let id else { return }
                Motion.animate(.scroll) { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }

    private var addTile: some View {
        Button(action: onAdd) {
            Image(glyph: "plus")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Palette.ink3)
                .frame(width: Self.tile, height: Self.tile)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.fillControlStrong, lineWidth: 1.5)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add exercise")
        .dropDestination(for: String.self) { items, _ in
            onDrop(items, nil)
            return true
        }
    }
}

/// One tile in the strip.
private struct LiftTile: View {
    let row: ExerciseRow
    let isSelected: Bool
    let action: () -> Void

    private var sets: [WorkoutSet] { row.entries.flatMap(\.sets) }
    private var isDone: Bool { row.entries.allSatisfy(\.isDone) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                drawing
                    .frame(width: LiftStrip.tile, height: LiftStrip.tile)
                    .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.accentText, lineWidth: 2)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if isDone { check.offset(x: 3, y: -3) }
                    }
                ticks
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .motion(.tap, value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: row.entries.map(\.exercise.name).joined(separator: ", ")))
        .accessibilityValue(Text("\(sets.count(where: \.isLogged)) of \(sets.count) sets logged"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var drawing: some View {
        let ids = row.entries.map(\.exercise.exerciseID)
        Group {
            if ids.count > 1 {
                // A superset: its first two drawings, overlapping.
                ZStack {
                    ExerciseIcon(ids[0], size: 32).offset(x: -8, y: -6)
                    ExerciseIcon(ids[1], size: 32).offset(x: 8, y: 6)
                }
            } else if let id = ids.first {
                ExerciseIcon(id, size: 44)
            }
        }
        .opacity(isDone && !isSelected ? 0.45 : 1)
    }

    private var check: some View {
        Image(glyph: "checkmark")
            .font(.topsetMicro)
            .foregroundStyle(Palette.onAccent)
            .frame(width: 18, height: 18)
            .background(Palette.accent, in: .circle)
            .background(Palette.bg, in: Circle().inset(by: -2))
    }

    /// One tick per set, blue once logged; a long lift's ticks share the width.
    private var ticks: some View {
        HStack(spacing: 3) {
            ForEach(sets) { set in
                Capsule()
                    .fill(set.isLogged ? Palette.accentText : Palette.fillControlStrong)
                    .frame(height: 4)
            }
        }
        .frame(width: LiftStrip.tile, height: 4)
        .motion(.tap, value: sets.count(where: \.isLogged))
    }
}
