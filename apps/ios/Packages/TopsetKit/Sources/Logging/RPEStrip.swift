import DesignSystem
import SwiftUI
import Training

/// True RPE, asked once after a working set: eight pills in two rows, each
/// with the reps left in reserve. Always skippable; it never blocks the next set.
struct RPEStrip: View {
    let setLabel: String
    let onPick: (Double) -> Void
    let onSkip: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space.s2), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("RPE").font(.topsetHeadline)
                Text("Set \(setLabel) · reps left in the tank")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                Spacer()
                Button("Skip", action: onSkip)
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: HitTarget.min)
            }
            LazyVGrid(columns: columns, spacing: Space.s2) {
                ForEach(RPE.values, id: \.self) { value in
                    pill(value)
                }
            }
        }
    }

    private func pill(_ value: Double) -> some View {
        Button {
            onPick(value)
        } label: {
            VStack(spacing: 2) {
                Text(verbatim: decimalText(value)).numberStyle(.sm)
                Text(verbatim: RPE.reserveLabel(value))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: HitTarget.gym)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("RPE \(decimalText(value)), \(RPE.reserveLabel(value))")
    }
}
