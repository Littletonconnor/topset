import DesignSystem
import SwiftUI

/// Logged sets as wrapping chips: warm-ups outlined, the top set tinted volt.
struct SetChips: View {
    let chips: [DaySummary.Chip]

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(chips.enumerated()), id: \.offset) { _, chip in
                Text(verbatim: chip.text)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ink(chip.kind))
                    .padding(.horizontal, 10)
                    .frame(minHeight: 30)
                    .background { background(chip.kind) }
                    .accessibilityLabel(chip.kind == .warmup ? "Warm-up \(chip.text)" : chip.text)
            }
        }
    }

    private func ink(_ kind: DaySummary.Chip.Kind) -> Color {
        switch kind {
        case .warmup: Palette.ink2
        case .working: Palette.ink
        case .top: Palette.accentText
        }
    }

    @ViewBuilder
    private func background(_ kind: DaySummary.Chip.Kind) -> some View {
        switch kind {
        case .warmup: Capsule().strokeBorder(Palette.fillControlStrong, lineWidth: 1)
        case .working: Capsule().fill(Palette.fillControl)
        case .top: Capsule().fill(Palette.accentText.opacity(0.14))
        }
    }
}
