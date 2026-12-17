import DesignSystem
import SwiftUI

/// A small timer ring, the mark the tucked pill and the big timer share:
/// a faint track and a blue arc of what's left, from twelve o'clock.
struct RestRing: View {
    let fraction: Double
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(Palette.fillControlStrong, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Palette.accentText, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .accessibilityHidden(true)
    }
}
