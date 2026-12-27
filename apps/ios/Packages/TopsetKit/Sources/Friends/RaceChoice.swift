import DesignSystem
import SwiftUI

/// One row of a new challenge's kinds, with a title over it: tiles to scroll
/// past, or in the largest text one across.
struct RaceShelf: View {
    let title: LocalizedStringKey
    let kinds: [Race.Kind]
    let sides: [Race.Side]
    let onOpen: (Race.Kind) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            TitledSection(title) {}.padding(.horizontal, Space.s4)
            if typeSize.isAccessibilitySize {
                VStack(spacing: Space.s4) { choices(width: nil) }.padding(.horizontal, Space.s4)
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: Space.s3) { choices(width: 224) }
                        // Every tile is as tall as the tallest.
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Space.s4)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func choices(width: CGFloat?) -> some View {
        ForEach(kinds, id: \.self) { kind in
            RaceChoice(kind: kind, sides: sides) { onOpen(kind) }.frame(width: width)
        }
    }
}

/// What a challenge is, in one picture with its name and what you do in the
/// sky. It opens how it goes.
struct RaceChoice: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let action: () -> Void

    private static let picture: CGFloat = 146

    var body: some View {
        let light = TrailLight(at: .now)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: RaceText.name(kind)).font(.topsetHeadline)
                Text(verbatim: RaceText.hint(kind)).font(.topsetFootnote)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .trailInk(light)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding([.horizontal, .top], Space.s4)
            // The tallest words on the shelf set the height of every tile.
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.bottom, Self.picture)
            .background {
                RacePicture(
                    kind: kind, sides: sides, ready: kind == .workouts || kind == .distance || kind == .firstMiles,
                    place: .underWords(height: Self.picture), light: light, faceSize: 30)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .practiceRing(kind == .pushUps ? .race : nil, in: .rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(RaceText.name(kind)). \(RaceText.hint(kind))"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, action)
    }
}
