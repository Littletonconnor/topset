import DesignSystem
import SwiftUI

/// Rest's up: for three seconds the bar turns blue and says Go, so it is
/// seen from across the rack; then it leaves, because the set's own card has
/// its check. While another lift is on screen it keeps the next set's Log
/// instead: blue first, then glass with Log the one blue button. No time over
/// is counted. Same glass throughout, so it changes colour in place.
extension RestDock {
    /// Go, across the whole bar; a tap sends it off early.
    func go(label: String) -> some View {
        Button(action: onDismiss) {
            Text("Go")
                .numberStyle(.xl)
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity)
                .frame(minHeight: Self.height)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Palette.accent).interactive(), in: AnyShape(Capsule()))
        .glassEffectID(Self.glassID, in: glass)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown(onDismiss))
        .accessibilityLabel(Text(verbatim: "\(label), \(String(localized: "Go"))"))
        .accessibilityHint("Puts the bar away")
    }

    func blue(label: String) -> some View {
        row {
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
                    .barButton(stacked: stacked)
                    .background(Palette.onAccent, in: .capsule)
                    .contentShape(.capsule)
                    // A white capsule with blue ink on the blue bar, in both modes.
                    .environment(\.colorScheme, .light)
            }
            .buttonStyle(.plain)
        }
        .barSize(stacked: stacked)
        .glassEffect(.regular.tint(Palette.accent).interactive(), in: shape)
        .glassEffectID(Self.glassID, in: glass)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown(onDismiss))
        .accessibilityAction(named: "Close", onDismiss)
    }

    /// Glass again: Go in blue, "Rest over" over "240 × 4 @ 8", and
    /// Log set 2 as the bar's one blue button (Close when nothing is left).
    func calm(lead: String, label: String) -> some View {
        row {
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
                    .barButton(stacked: stacked)
                    .background(logTitle == nil ? Palette.fillControlStrong : Palette.accent, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
        .barSize(stacked: stacked)
        .glassEffect(.regular.interactive(), in: shape)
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
