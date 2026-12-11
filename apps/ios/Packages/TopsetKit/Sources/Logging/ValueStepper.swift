import DesignSystem
import SwiftUI

/// Big minus and plus buttons around a number, used instead of the keyboard.
/// Hold a button to repeat; each step ticks a selection haptic.
struct ValueStepper: View {
    let label: LocalizedStringKey
    @Binding var value: Double
    let step: Double
    let range: ClosedRange<Double>
    let unit: String?
    let hint: String?
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(label)
            HStack(spacing: Space.s3) {
                stepButton(-step)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: format(value))
                        .numberStyle(.xl)
                        .contentTransition(.numericText(value: value))
                    if let unit {
                        Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: change(by: step)
                    case .decrement: change(by: -step)
                    @unknown default: break
                    }
                }
                stepButton(step)
            }
            if let hint {
                Text(verbatim: hint)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity)
            }
        }
        .sensoryFeedback(.selection, trigger: value)
    }

    private func stepButton(_ delta: Double) -> some View {
        Button {
            change(by: delta)
        } label: {
            Text(verbatim: delta < 0 ? "−\(format(-delta))" : "+\(format(delta))")
                .font(.topsetHeadline)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
                .frame(width: HitTarget.primary, height: HitTarget.primary)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(delta < 0 ? value <= range.lowerBound : value >= range.upperBound)
        .accessibilityLabel(delta < 0 ? "Less" : "More")
    }

    private func change(by delta: Double) {
        value = min(range.upperBound, max(range.lowerBound, value + delta))
    }
}
