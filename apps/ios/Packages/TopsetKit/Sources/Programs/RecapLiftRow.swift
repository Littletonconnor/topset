import DesignSystem
import SwiftUI
import Training

/// A lift that went up on a program: what it gained in green over the set it started from, its best since on the
/// right, and its history a tap away.
struct RecapLiftRow: View {
    let row: BlockRecap.Row

    var body: some View {
        let gain = row.gain
        let size = Text("\(Image(systemName: "arrow.up")) \(gain.up)").fontWeight(.semibold)
            .foregroundStyle(Palette.statusUp)
        SideBySide(alignment: .center) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(row.id, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("\(size) from \(gain.from)").font(.topsetFootnote).monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
            }
        } trailing: {
            HStack(spacing: Space.s3) {
                Text(verbatim: row.best).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                Chevron()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }
}
