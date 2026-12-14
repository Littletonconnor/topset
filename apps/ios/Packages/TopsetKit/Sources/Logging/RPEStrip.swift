import DesignSystem
import SwiftUI
import Training

/// True RPE for a set just logged with its check, asked in that set's own
/// row: its RPE cell shows a blue "RPE" tag, and tapping it opens these five
/// keys right there, reps left under each. One tap, or ignore it; the tag
/// goes when the next set is logged. A set logged from the keypad already
/// had its RPE field, so it is never asked twice. Warm-ups are never asked.
struct RPEStrip: View {
    /// "Set 1 · 240 × 4".
    let title: String
    let onPick: (Double) -> Void

    var body: some View {
        VStack(spacing: Space.s2) {
            Text("\(title) · how many more reps?")
                .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                .foregroundStyle(Palette.ink2)
            HStack(spacing: Space.s1) {
                ForEach(RPE.values, id: \.self) { value in
                    key(value)
                }
            }
        }
        .padding(Space.s3)
        .frame(width: 340)
    }

    private func key(_ value: Double) -> some View {
        Button {
            onPick(value)
        } label: {
            VStack(spacing: Space.s1) {
                Text(verbatim: decimalText(value)).numberStyle(.md).fontWeight(.semibold)
                Text(verbatim: RPE.reserveLabel(value))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: 62)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("RPE \(decimalText(value)), \(RPE.reserveLabel(value))")
    }

}
