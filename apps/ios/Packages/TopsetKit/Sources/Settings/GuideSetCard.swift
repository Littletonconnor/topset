import DesignSystem
import SwiftUI
import Training

/// The set you're on, as the live workout draws it: the numbers filled in and
/// one check.
struct GuideSetCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text("Set 1 of 3").font(.topsetHeadline).foregroundStyle(Palette.ink)
            HStack(spacing: Space.s2) {
                field(WeightUnit.current.symbol, GuidePicture.load(lb: 135, kg: 60))
                field(String(localized: "Reps"), "10")
                Image(systemName: "checkmark")
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: Self.height, height: Self.height)
                    .background(Palette.accent, in: .rect(cornerRadius: Radius.md))
            }
        }
        .padding(Space.s4)
        .cardSurface()
    }

    private static let height: CGFloat = 64

    private func field(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetMicro).foregroundStyle(Palette.ink2)
            Text(verbatim: value).numberStyle(.md).foregroundStyle(Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.horizontal, Space.s3)
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .leading)
        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
    }
}
