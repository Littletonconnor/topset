import DesignSystem
import SwiftUI

/// The rest bar's progress: a rounded blue shape inside the bar that
/// shrinks to the left as rest runs out, deeper in the last ten seconds.
/// Its end is as round as the bar's, so there is no hard edge.
struct RestFill: View {
    let fraction: Double
    let hot: Bool

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Palette.accent.opacity(hot ? 0.4 : 0.22))
                .frame(width: proxy.size.width * fraction)
        }
        .accessibilityHidden(true)
    }
}
