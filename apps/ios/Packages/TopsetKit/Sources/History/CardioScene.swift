import DesignSystem
import SwiftUI

/// The top of a cardio page: the lifter large on a mountain trail in front of
/// the plate, or in the gym or the pool for what is done there, with the span's number in the sky.
struct CardioScene: View {
    /// Whose drawing it is: the last one done.
    let exerciseID: String
    let title: String
    /// Nil while it is read, and before the first one.
    let headline: CardioHeadline?
    /// What stands in for the number before the first one.
    var emptyNote: String?
    let place: SkyPlace
    let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    /// From under the bars to the page, with the words beside the lifter.
    private static let height: CGFloat = 314
    /// The lifter's own room under words too large to stand beside them.
    private static let under: CGFloat = 230
    /// The words' share of the width: the plate starts past it.
    private static let share: CGFloat = 0.5

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: 0) {
            words(isLarge: isLarge)
                .foregroundStyle(light.ink)
                .padding(.horizontal, Space.s5)
                .padding(.top, Space.s1)
            if isLarge { Color.clear.frame(height: Self.under) }
        }
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .topLeading)
        .padding(.top, place.top)
        .background {
            TrailScene(exerciseID, light: light, tuck: SkyPlace.tuck).padding(.horizontal, -place.margin)
        }
    }

    private func words(isLarge: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if headline == nil, let emptyNote {
                Text(verbatim: emptyNote).font(.topsetBody).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: isLarge ? nil : place.width * Self.share, alignment: .leading)
            } else {
                // Held open while it is read, so nothing moves when it is.
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: headline?.number ?? " ").numberStyle(.hero)
                        .contentTransition(.numericText())
                    if let unit = headline?.unit { Text(verbatim: unit).font(.topsetTitle2) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: headline?.name ?? " ")
                    if let before = headline?.before { Text(verbatim: before) }
                }
                .font(.topsetBody)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isLarge ? nil : place.width * Self.share, alignment: .leading)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
