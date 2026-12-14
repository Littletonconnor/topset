import DesignSystem
import SwiftUI
import Training

/// The column titles over a set table: Set · Last time · lb · Reps, or
/// Set · Last time · Reps on a bodyweight lift logged in reps alone.
/// Built from the same widths as `SetRow`, so every column lines up with
/// the numbers under it; only Last time stretches, and it clips.
struct SetTableHeader: View {
    /// The Set column: wider in a superset, for "1A".
    var setWidth: CGFloat = SetTable.set
    let showsLastTime: Bool
    /// The numbers the rows show: their headings, "lb · Reps", "Time", "lb · yd", "−lb · Reps".
    let columns: SetColumns

    var body: some View {
        HStack(spacing: Space.s1) {
            column("Set").frame(width: setWidth)
            if showsLastTime {
                column("Last time").frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }
            let numbers = columns.columns
            ForEach(Array(numbers.enumerated()), id: \.offset) { index, number in
                column(LocalizedStringKey(columns.title(number)))
                    .frame(width: SetTable.width(of: index, in: numbers.count))
            }
            Color.clear.frame(width: SetTable.check, height: 1)
        }
        .padding(.horizontal, Space.s1)
        .padding(.top, Space.s1)
        .accessibilityHidden(true)
    }

    private func column(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.topsetMicro).textCase(.uppercase).tracking(0.6).foregroundStyle(Palette.ink2)
            .lineLimit(1)
    }
}
