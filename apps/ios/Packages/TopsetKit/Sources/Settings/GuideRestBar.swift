import DesignSystem
import SwiftUI

/// The rest bar partway through a rest.
struct GuideRestBar: View {
    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: "1:48").numberStyle(.lg).foregroundStyle(Palette.ink)
            VStack(alignment: .leading, spacing: 2) {
                Text("Rest, then").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text(verbatim: String(localized: "Set 2 · \(GuidePicture.load(lb: 135, kg: 60)) × 10"))
                    .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
            }
            Spacer(minLength: 0)
            GuidePill(title: "Skip rest")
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
