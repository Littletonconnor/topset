import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// The row of lifts across the top of the live workout: one tile per lift or
/// superset, its drawing over a tick for every working set (warm-ups never
/// show), blue once logged. The
/// lift on screen has a blue ring, a finished one a check. Tap a tile to go
/// to that lift, + to add one. Hold a tile and drag it: the others make room
/// as it passes, like icons on the Home Screen, and it stays where you let go.
struct LiftStrip: View {
    let rows: [ExerciseRow]
    /// The first lift of the row on screen.
    let selected: WorkoutExercise.ID?
    let onSelect: (ExerciseRow) -> Void
    let onAdd: () -> Void
    /// Moves the row (a lift, or a whole superset) before another row's first
    /// lift, or to the end for nil.
    let onMove: (_ row: ExerciseRow.ID, _ before: WorkoutExercise?) -> Void

    static let tile: CGFloat = 52

    /// Counts the places a drag moved through, for a tick each time.
    @State private var moves = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Space.s2) {
                    ForEach(rows) { row in
                        LiftTile(row: row, isSelected: row.id == selected) { onSelect(row) }
                            .id(row.id)
                            .onDrag {
                                // The drag names its row, so a drop reads it from the drag
                                // itself: nothing to go stale when it's let go elsewhere.
                                let provider = NSItemProvider(object: LiftDrag.block(row.id) as NSString)
                                provider.suggestedName = LiftDrag.block(row.id)
                                return provider
                            }
                            .onDrop(of: [.plainText], delegate: drop(onto: row.id))
                            .accessibilityAction(named: Text("Move earlier")) { step(row, by: -1) }
                            .accessibilityAction(named: Text("Move later")) { step(row, by: 1) }
                    }
                    addTile
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s1)
            }
            .scrollIndicators(.hidden)
            .cue(.selection, trigger: moves)
            .onChange(of: selected) { _, id in
                guard let id else { return }
                Motion.animate(.scroll) { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }

    private var addTile: some View {
        Button(action: onAdd) {
            Image(systemName: "plus")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Palette.ink3)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: Self.tile, height: Self.tile)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.fillControlStrong, lineWidth: 1.5)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add exercise")
        .onDrop(of: [.plainText], delegate: drop(onto: nil))
    }

    /// VoiceOver's way to reorder: one place earlier (-1) or later (1).
    private func step(_ row: ExerciseRow, by offset: Int) {
        guard let next = ExerciseRow.neighbour(of: row.id, in: rows, step: offset),
            let place = ExerciseRow.dropPlace(of: row.id, onto: next.id, in: rows)
        else { return }
        onMove(row.id, place?.entries.first?.exercise)
    }

    /// The drop target for one tile, or for + (nil): the end of the workout.
    private func drop(onto target: ExerciseRow.ID?) -> StripDrop {
        StripDrop { id in
            let place: ExerciseRow??
            if let target {
                place = ExerciseRow.dropPlace(of: id, onto: target, in: rows)
            } else {
                place = rows.last?.id == id ? nil : .some(nil)
            }
            guard let place else { return }
            moves += 1
            onMove(id, place?.entries.first?.exercise)
        }
    }
}

/// Reorders the strip live as a dragged tile passes over another tile: the
/// lift moves the moment it enters, so letting go anywhere keeps it there,
/// and the drop is a move, never a copy (no green +). Drags from elsewhere,
/// like a set, carry no row and are refused.
private struct StripDrop: DropDelegate {
    let move: (ExerciseRow.ID) -> Void

    /// The row a strip drag carries, named on its item; nil for any other drag.
    private func row(_ info: DropInfo) -> ExerciseRow.ID? {
        info.itemProviders(for: [.plainText]).lazy.compactMap { $0.suggestedName.flatMap(LiftDrag.blockID) }.first
    }

    func validateDrop(info: DropInfo) -> Bool { row(info) != nil }

    func dropEntered(info: DropInfo) {
        guard let id = row(info) else { return }
        move(id)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: row(info) == nil ? .forbidden : .move)
    }

    func performDrop(info: DropInfo) -> Bool { row(info) != nil }
}

/// One tile in the strip.
private struct LiftTile: View {
    let row: ExerciseRow
    let isSelected: Bool
    let action: () -> Void

    private var sets: [WorkoutSet] { row.workingSets }
    private var isDone: Bool { row.isDone }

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
        // Ignoring the children takes the button's own trait with them.
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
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
        DoneCheck(size: 18)
            .background(Palette.bg, in: Circle().inset(by: -2))
    }

    /// One tick per working set, blue once logged; a long lift's ticks share the width.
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
