import SwiftUI

/// The top of a card, with what it is about over the sky of a picture. It grows with its words, so they end above
/// the hills. It runs to the card's edges, so the card clips it. At the largest text sizes the picture goes and the
/// words stand on the card.
public struct SceneHeader<Picture: View>: View {
    private let eyebrow: String
    private let title: String
    private let light: TrailLight
    private let below: CGFloat?
    private let picture: Picture

    /// - Parameters:
    ///   - below: how much of the picture's foot the words stay above; nil where they only stay in the sky.
    ///   - picture: fills the header.
    public init(
        eyebrow: String, title: String, light: TrailLight, below: CGFloat? = nil, @ViewBuilder picture: () -> Picture
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.light = light
        self.below = below
        self.picture = picture()
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        if typeSize.isAccessibilitySize {
            words(eyebrow: Palette.ink2, title: Palette.ink, lines: nil)
                .padding(.top, Space.s5)
        } else {
            InTheSky(
                width: { [below] in below == nil ? min($0, 212) : $0 },
                height: { [below] in LiftSceneHeader.height(words: $0, below: below) }
            ) {
                words(eyebrow: light.ink, title: light.ink, lines: below == nil ? 3 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Space.s4)
            }
            .background { picture }
        }
    }

    private func words(eyebrow eyebrowInk: Color, title titleInk: Color, lines: Int?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: eyebrow).font(.topsetFootnote.weight(.semibold)).foregroundStyle(eyebrowInk)
                .lineLimit(lines.map { _ in 2 })
            Text(verbatim: title).font(.topsetTitle1).foregroundStyle(titleInk)
                .lineLimit(lines).minimumScaleFactor(0.8)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s5)
    }
}

/// The top of a card about what the lifter will do: the exercise in the landscape on the trailing side, and what it is
/// over the sky on the other.
public struct LiftSceneHeader: View {
    private let exerciseID: String
    private let eyebrow: String
    private let title: String
    private let light: TrailLight

    nonisolated static let height: CGFloat = 148
    /// The tallest the lifter gets, however many words the picture grows for.
    private static let lifter: CGFloat = 124

    /// How tall a picture is so `words` of this height end in the sky, or above what stands `below` them.
    nonisolated static func height(words: CGFloat, below: CGFloat? = nil) -> CGFloat {
        max(height, below.map { words + $0 } ?? (words / SceneSize.sky).rounded(.up))
    }

    public init(_ exerciseID: String, eyebrow: String, title: String, light: TrailLight) {
        self.exerciseID = exerciseID
        self.eyebrow = eyebrow
        self.title = title
        self.light = light
    }

    public var body: some View {
        SceneHeader(eyebrow: eyebrow, title: title, light: light) {
            LiftScene(exerciseID, light: light, across: 0.74, tallest: Self.lifter)
        }
    }
}
