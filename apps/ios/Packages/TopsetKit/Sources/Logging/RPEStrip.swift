import DesignSystem
import SwiftUI
import Training

/// True RPE for a set just logged with its check: one row of five keys
/// riding on top of the rest bar, reps left under each. One tap, or ignore
/// it; it goes when the next set is logged or rest ends. A set logged from
/// the keypad already had its RPE field, so it is never asked twice.
struct RPEStrip: View {
    let setLabel: String
    let onPick: (Double) -> Void

    var body: some View {
        HStack(spacing: Space.s1) {
            VStack(alignment: .leading, spacing: 0) {
                Text("RPE").font(.topsetFootnote.weight(.bold)).foregroundStyle(Palette.ink)
                Text("set \(setLabel)").font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink2)
            }
            .frame(width: 52, alignment: .leading)
            .accessibilityElement(children: .combine)
            ForEach(RPE.values, id: \.self) { value in
                pill(value)
            }
        }
        .padding(.leading, Space.s2)
    }

    private func pill(_ value: Double) -> some View {
        Button {
            onPick(value)
        } label: {
            VStack(spacing: 0) {
                Text(verbatim: decimalText(value)).font(.system(.headline, weight: .semibold)).monospacedDigit()
                Text(verbatim: RPE.reserveLabel(value))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("RPE \(decimalText(value)), \(RPE.reserveLabel(value))")
    }
}
