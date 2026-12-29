import DesignSystem
import SwiftUI

/// The big rest timer's buttons: −15 s, Skip, +15 s in one row, Skip in
/// the middle where the thumb lands.
struct RestControls: View {
    let onAdjust: (Int) -> Void
    let onSkip: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            nudge("−15 s", by: -15).accessibilityLabel("Rest 15 seconds less")
            Button {
                onSkip()
            } label: {
                Text("Skip")
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(Palette.onAccent)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
                    .background(Palette.accent, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Skip rest")
            nudge("+15 s", by: 15).accessibilityLabel("Rest 15 seconds more")
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        // Three across: past this size the words no longer fit beside each other.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func nudge(_ title: LocalizedStringKey, by seconds: Int) -> some View {
        Button {
            onAdjust(seconds)
        } label: {
            Text(title)
                .font(.system(.body, weight: .semibold)).monospacedDigit()
                .foregroundStyle(Palette.ink)
                .fixedSize()
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.primary)
                .background(Palette.fillControl, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
