import DesignSystem
import SwiftUI

/// Rest's up: for three seconds the bar turns blue and says Go, so it is
/// seen from across the rack; then it settles back to glass, the time over
/// counting up in blue and the next set's Log the one blue button. Same
/// glass throughout, so it changes colour in place.
extension RestDock {
    func blue(label: String) -> some View {
        HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    Text("Go")
                        .numberStyle(.lg)
                        .fontWeight(.bold)
                        .fixedSize()
                    next(label: label, line: upNext?.set)
                }
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            Button(action: logTitle == nil ? onDismiss : onLogNext) {
                endLabel
                    .foregroundStyle(Palette.accentText)
                    .padding(.horizontal, Space.s4)
                    .frame(height: Self.height - 2 * Self.inset)
                    .background(Palette.onAccent, in: .capsule)
                    .contentShape(.capsule)
                    // A white capsule with blue ink on the blue bar, in both modes.
                    .environment(\.colorScheme, .light)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, Self.inset)
        .frame(height: Self.height)
        .glassEffect(.regular.tint(Palette.accent).interactive(), in: .capsule)
        .glassEffectID(Self.glassID, in: glass)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown(onDismiss))
        .accessibilityAction(named: "Close", onDismiss)
    }

    /// Glass again: "+0:14" in blue, "Rest over" over "240 × 4 @ 8", and
    /// Log set 2 as the bar's one blue button (Close when nothing is left).
    func calm(lead: String, label: String) -> some View {
        HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    Text(verbatim: lead)
                        .numberStyle(.lg)
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .fixedSize()
                    next(label: label, line: logTitle == nil ? upNext?.set : upNext?.figure)
                        .foregroundStyle(Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            Button(action: logTitle == nil ? onDismiss : onLogNext) {
                endLabel
                    .foregroundStyle(logTitle == nil ? Palette.ink : Palette.onAccent)
                    .padding(.horizontal, Space.s4)
                    .frame(height: Self.height - 2 * Self.inset)
                    .background(logTitle == nil ? Palette.fillControlStrong : Palette.accent, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, Self.inset)
        .frame(height: Self.height)
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID(Self.glassID, in: glass)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown(onDismiss))
        .accessibilityAction(named: "Close", onDismiss)
    }

    /// "✓ Log set 2", or Close once every set is logged.
    private var endLabel: some View {
        Group {
            if let logTitle {
                Label(logTitle, systemImage: "checkmark")
            } else {
                Text("Close")
            }
        }
        .font(.system(.callout, weight: .semibold))
        .lineLimit(1)
        .fixedSize()
    }
}
