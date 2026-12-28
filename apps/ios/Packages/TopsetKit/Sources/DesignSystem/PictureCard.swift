import SwiftUI

/// A card with a picture: a few words at the top and the picture that says the same
/// thing, filling the card behind them. It grows with its words, so they
/// never run into the picture. At the largest text sizes the picture stands
/// above the words instead.
public struct PictureCard<Words: View, Picture: View>: View {
    private let height: CGFloat
    private let foot: CGFloat
    private let aside: CGFloat
    private let words: Words
    private let picture: Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - height: how tall the card is at the default text size.
    ///   - foot: the part of the picture under the words that they stay out of.
    ///   - aside: the width on the trailing side they stay out of.
    public init(
        height: CGFloat, foot: CGFloat = Space.s4, aside: CGFloat = Space.s4,
        @ViewBuilder words: () -> Words, @ViewBuilder picture: () -> Picture
    ) {
        self.height = height
        self.foot = foot
        self.aside = aside
        self.words = words()
        self.picture = picture()
    }

    public var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    picture.frame(maxWidth: .infinity, alignment: .bottomTrailing).frame(height: height)
                        .clipped()
                    words.frame(maxWidth: .infinity, alignment: .leading).padding(Space.s4)
                }
            } else {
                InTheSky(
                    width: { [aside] in max($0 - aside, 0) }, height: { [height, foot] in max(height, $0 + foot) }
                ) {
                    words
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding([.top, .leading], Space.s4)
                }
                .background(alignment: .bottomTrailing) { picture }
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .contentShape(.rect(cornerRadius: Radius.xl))
        // The words are one element already; a button beside them stays its own.
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    PictureCard(height: 164, aside: 172) {
        Text(verbatim: "Lose fat").font(.topsetHeadline)
    } picture: {
        WeightDial(now: 182.4, from: 184.1)
    }
    .padding()
    .background(Palette.bg)
}
