import DesignSystem
import SwiftUI

/// The tapped day's name on the calendar's ground. A tap on it goes back to the whole month.
struct ChosenDayTag: View {
    /// As tall as the keys it stands in for, so the list under the picture stays where it is.
    static let height: CGFloat = 32

    let day: ChosenDay
    let onClose: () -> Void

    var body: some View {
        Button(action: onClose) {
            HStack(spacing: Space.s2) {
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: day.title())
                    Text(verbatim: day.shortTitle())
                }
                .font(.topsetCallout.weight(.semibold))
                .maxLines(1)
                Image(systemName: "xmark.circle.fill").symbolRenderingMode(.hierarchical)
            }
            .onSky(.day)
            .padding(.leading, Space.s3)
            .padding(.trailing, Space.s2)
            .frame(minHeight: Self.height)
            .background(.white, in: .capsule)
            // A full-size target round a small tag.
            .padding(.vertical, (HitTarget.min - Self.height) / 2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, (Self.height - HitTarget.min) / 2)
        .accessibilityLabel(day.title())
        .accessibilityHint("Shows the whole month")
    }
}
