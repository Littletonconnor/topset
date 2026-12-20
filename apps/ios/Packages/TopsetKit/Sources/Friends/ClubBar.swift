import DesignSystem
import SwiftUI

/// The month's distance against the goal, as one rounded bar.
struct ClubBar: View {
    let fill: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.ink.opacity(0.08))
                Capsule().fill(Palette.accent).frame(width: proxy.size.width * fill)
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
