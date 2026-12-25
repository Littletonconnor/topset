import DesignSystem
import SwiftUI

/// One row of a new challenge's kinds, with a title over it: tiles to scroll
/// past, or in the largest text one across.
struct RaceShelf: View {
    let title: LocalizedStringKey
    let kinds: [Race.Kind]
    let sides: [Race.Side]
    @Binding var picked: Race.Kind

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            TitledSection(title) {}.padding(.horizontal, Space.s4)
            if typeSize.isAccessibilitySize {
                VStack(spacing: Space.s4) { choices(width: nil) }.padding(.horizontal, Space.s4)
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: Space.s3) { choices(width: 214) }
                        .padding(.horizontal, Space.s4)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func choices(width: CGFloat?) -> some View {
        ForEach(kinds, id: \.self) { kind in
            RaceChoice(kind: kind, sides: sides, picked: picked == kind) {
                Motion.animate(.tap) { picked = kind }
            }
            .frame(width: width)
        }
    }
}

/// What a challenge is: its picture with everyone picked as they stand this week, or
/// at the start for one lift and all cardio, since a friend's show once it is on. A game's shows how it goes.
struct RaceChoice: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let picked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                picture
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: RaceText.name(kind)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: RaceText.rule(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                .maxLines(2)
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .overlay {
                if picked { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 3) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .practiceRing(kind == .distance ? .race : nil, in: .rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(RaceText.name(kind)). \(RaceText.rule(kind))"))
        .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
    }

    private var picture: some View {
        RacePicture(kind: kind, sides: sides, ready: kind == .workouts || kind == .distance)
            .frame(height: 150)
            .overlay(alignment: .topTrailing) {
                if picked {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.topsetTitle2)
                        .inFixedShape()
                        .foregroundStyle(Palette.onAccent, Palette.accent)
                        .padding(Space.s3)
                }
            }
    }
}
