import SwiftUI

/// A pinned card: a few words at the top and the picture that says the same
/// thing, filling the card behind them. It grows with its words, so they
/// never run into the picture. At the largest text sizes the picture stands
/// above the words instead.
public struct PictureCard<Words: View, Picture: View>: View {
    private let height: CGFloat
    private let foot: CGFloat
    private let aside: CGFloat
    private let ink: Color?
    private let words: Words
    private let picture: Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - height: how tall the card is at the default text size.
    ///   - foot: the part of the picture under the words that they stay out of.
    ///   - aside: the width on the trailing side they stay out of.
    ///   - ink: the words' colour over a landscape; nil on a plain card.
    public init(
        height: CGFloat, foot: CGFloat = Space.s4, aside: CGFloat = Space.s4, ink: Color? = nil,
        @ViewBuilder words: () -> Words, @ViewBuilder picture: () -> Picture
    ) {
        self.height = height
        self.foot = foot
        self.aside = aside
        self.ink = ink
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
                    words.environment(\.pictureInk, ink)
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

extension EnvironmentValues {
    /// The colour of words over a landscape; nil where they stand on a card.
    @Entry var pictureInk: Color?
}

#Preview {
    VStack(spacing: Space.s3) {
        PictureCard(height: 176, foot: 64, aside: 160, ink: TrailLight.day.ink) {
            PictureWords("New best · Back Squat", [.init("305 × 5")], detail: "Up 10 lb since Nov 19")
        } picture: {
            LiftScene("back-squat", light: .day, across: 0.77)
        }
        PictureCard(height: 164, aside: 172) {
            PictureWords("Body weight", [.init("182.4")], detail: "Down 1.7 since Nov 20")
        } picture: {
            WeightDial(now: 182.4, from: 184.1)
        }
        PictureCard(height: 164, aside: 172) {
            PictureAsk("See which way your weight is heading", button: "Log body weight") {}
        } picture: {
            WeightDial(now: nil)
        }
    }
    .padding()
    .background(Palette.bg)
}
