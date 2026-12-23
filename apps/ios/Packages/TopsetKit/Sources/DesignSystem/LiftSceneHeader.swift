import SwiftUI

/// The top of a card about what the lifter will do: the exercise in the
/// landscape on the trailing side, and what it is over the sky on the other.
/// It runs to the card's edges, so the card clips it. At the largest text
/// sizes the picture goes and the words stand on the card.
public struct LiftSceneHeader: View {
    private let exerciseID: String
    private let eyebrow: String
    private let title: String
    private let light: TrailLight

    public static let height: CGFloat = 148

    public init(_ exerciseID: String, eyebrow: String, title: String, light: TrailLight) {
        self.exerciseID = exerciseID
        self.eyebrow = eyebrow
        self.title = title
        self.light = light
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        if typeSize.isAccessibilitySize {
            words(eyebrow: Palette.ink2, title: Palette.ink, lines: nil)
                .padding(.top, Space.s5)
        } else {
            LiftScene(exerciseID, light: light, across: 0.74)
                .frame(height: Self.height)
                .overlay(alignment: .topLeading) {
                    words(eyebrow: light.ink, title: light.ink, lines: 3)
                        .frame(maxWidth: 212, alignment: .leading)
                        .padding(.top, Space.s4)
                }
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
