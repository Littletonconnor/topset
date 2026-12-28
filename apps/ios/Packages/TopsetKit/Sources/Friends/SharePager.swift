import DesignSystem
import Store
import SwiftUI

/// The pictures a lifter can send, side by side: the one in front whole, the
/// next one's edge showing, and a dot for each.
struct SharePager: View {
    let moments: [ShareMoment]
    @Binding var picked: Int?
    let card: (ShareMoment) -> ShareCard

    /// The most room a picture takes, so Send stays on the screen with it.
    static let tallest: CGFloat = 440
    private static let widest: CGFloat = 324

    /// How much smaller than life a picture shows: narrow enough for the next one's edge, short enough for the sheet.
    static func scale(_ height: CGFloat) -> CGFloat {
        min(widest / ShareLand.width, tallest / max(height, 1))
    }

    private var height: CGFloat {
        moments.map { ShareCard.height(of: $0, in: .post) }.map { $0 * Self.scale($0) }.max() ?? 0
    }

    var body: some View {
        VStack(spacing: Space.s3) {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s3) {
                    ForEach(moments.indices, id: \.self) { index in
                        page(moments[index]).containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 36, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $picked)
            .scrollIndicators(.hidden)
            .scrollDisabled(moments.count < 2)
            .frame(height: height)
            if moments.count > 1 { dots }
        }
    }

    private func page(_ moment: ShareMoment) -> some View {
        let height = ShareCard.height(of: moment, in: .post)
        let scale = Self.scale(height)
        return card(moment)
            .clipShape(.rect(cornerRadius: Radius.xl / scale))
            .scaleEffect(scale)
            .frame(width: ShareLand.width * scale, height: height * scale)
            .accessibilityElement(children: .combine)
    }

    private var dots: some View {
        HStack(spacing: Space.s2) {
            ForEach(moments.indices, id: \.self) { index in
                Circle().fill(index == picked ?? 0 ? Palette.ink : Palette.ink3).frame(width: 8, height: 8)
            }
        }
        .accessibilityHidden(true)
    }
}
