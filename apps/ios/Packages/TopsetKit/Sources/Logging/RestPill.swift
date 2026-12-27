import DesignSystem
import SwiftUI

/// The rest bar tucked away: the time and a small ring of what's left, in
/// a glass pill at the bottom trailing corner. It is the bar's own glass,
/// shrunk, so it grows back into the bar when tapped.
struct RestPill: View {
    let seconds: Int
    let fraction: Double
    let glass: Namespace.ID
    let onExpand: () -> Void

    var body: some View {
        Button(action: onExpand) {
            HStack(spacing: Space.s2) {
                RestRing(fraction: fraction, lineWidth: 3)
                    .frame(width: 20, height: 20)
                Text(verbatim: RestDock.clock(seconds))
                    .font(.system(.body, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(seconds <= RestDock.hotSeconds ? Palette.accentText : Palette.ink)
                    .contentTransition(.numericText(countsDown: true))
            }
            .padding(.leading, Space.s3)
            .padding(.trailing, Space.s4)
            .frame(minHeight: 48)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID(RestDock.glassID, in: glass)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, Space.s4)
        .accessibilityLabel(seconds == 1 ? "Rest, 1 second left" : "Rest, \(seconds) seconds left")
        .accessibilityHint("Shows the rest bar")
    }
}
