import DesignSystem
import SwiftUI

/// The rest bar partway through a rest.
struct GuideRestBar: View {
    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: "1:48").numberStyle(.lg).foregroundStyle(Palette.ink)
            Spacer(minLength: 0)
            GuidePill(title: "+15 s")
            GuidePill(title: "Skip")
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .background(alignment: .leading) {
            Palette.accentTint.containerRelativeFrame(.horizontal) { width, _ in width * 0.55 }
        }
        .background(Palette.surface1)
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
