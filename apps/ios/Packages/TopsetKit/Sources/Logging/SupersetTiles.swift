import DesignSystem
import Store
import SwiftUI

/// A superset's lifts across the top of its page, in place of a title: each a
/// tile with its drawing, its name and its letter, the one you're on ringed in
/// blue. A tap opens that lift's next set; a press and hold has its menu.
struct SupersetTiles<Menu: View>: View {
    let lifts: [WorkoutExercise]
    /// The lift whose set is in the card.
    let current: WorkoutExercise.ID?
    let onSelect: (WorkoutExercise) -> Void
    @ViewBuilder let menu: (WorkoutExercise) -> Menu

    @Environment(\.dynamicTypeSize) private var typeSize

    /// Up to three side by side, more in rows of two, one to a row at the largest text sizes.
    static func columns(_ count: Int, large: Bool) -> Int {
        if large { return 1 }
        return count <= 3 ? max(count, 1) : 2
    }

    var body: some View {
        let columns = Self.columns(lifts.count, large: typeSize.isAccessibilitySize)
        let rows = stride(from: 0, to: lifts.count, by: columns).map {
            Array(lifts[$0..<min($0 + columns, lifts.count)])
        }
        VStack(spacing: Space.s2) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: Space.s2) {
                    ForEach(row) { lift in tile(lift, drawn: columns < 3) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func tile(_ lift: WorkoutExercise, drawn: Bool) -> some View {
        let on = lift.id == current
        return Button {
            onSelect(lift)
        } label: {
            HStack(spacing: Space.s1) {
                if drawn { ExerciseIcon(lift.exerciseID, size: 38) }
                Text(verbatim: lift.name)
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(on ? Palette.ink : Palette.ink2)
                    .multilineTextAlignment(.leading)
                    .maxLines(2)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: lift.supersetPlace ?? "")
                    .font(.topsetLabel)
                    .foregroundStyle(on ? Palette.accentText : Palette.ink2)
            }
            .padding(.horizontal, Space.s2)
            .frame(maxWidth: .infinity, minHeight: 64, maxHeight: .infinity)
            .cardSurface()
            .overlay {
                if on { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accentText, lineWidth: 2.5) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu { menu(lift) }
        .accessibilityLabel(Text(verbatim: "\(lift.supersetPlace ?? ""), \(lift.name)"))
        .accessibilityHint(Text(on ? "" : "Opens its next set"))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}
