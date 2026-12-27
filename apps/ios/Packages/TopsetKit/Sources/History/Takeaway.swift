import DesignSystem
import SwiftUI

/// The one sentence a chart says, above it, so the answer reads before the
/// picture: "Up 14 lb since Sep 14." An arrow leads a gain; a level or lower
/// line gets none, so colour never carries the meaning alone.
struct Takeaway: View {
    let text: String
    let up: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Image(systemName: "arrow.up.right").font(.topsetCallout.weight(.bold)).foregroundStyle(Palette.statusUp)
                .opacity(up ? 1 : 0).frame(width: 16).inFixedShape().accessibilityHidden(true)
            Text(verbatim: text).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
