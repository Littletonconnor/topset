import DesignSystem
import SwiftUI
import Training

/// The column titles over a set table: Set · Last time · lb · Reps · RPE.
/// Built from the same widths as `SetRow`, so every column lines up with
/// the numbers under it; only Last time stretches, and it clips.
struct SetTableHeader: View {
    /// The Set column: wider in a superset, for "1A".
    var setWidth: CGFloat = SetTable.set
    let showsLastTime: Bool
    let timed: Bool

    var body: some View {
        HStack(spacing: Space.s1) {
            column("Set").frame(width: setWidth)
            if showsLastTime {
                column("Last time").frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }
            if timed {
                column("Time").frame(width: SetTable.load + SetTable.reps + Space.s1)
            } else {
                column(LocalizedStringKey(WeightUnit.current.symbol)).frame(width: SetTable.load)
                column("Reps").frame(width: SetTable.reps)
            }
            column("RPE").frame(width: SetTable.rpe)
            Color.clear.frame(width: SetTable.check, height: 1)
        }
        .padding(.horizontal, Space.s1)
        .padding(.top, Space.s1)
        .accessibilityHidden(true)
    }

    private func column(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.topsetMicro).textCase(.uppercase).tracking(0.6).foregroundStyle(Palette.ink3)
            .lineLimit(1)
    }
}
