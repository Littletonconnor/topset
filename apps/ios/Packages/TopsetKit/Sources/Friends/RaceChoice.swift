import DesignSystem
import SwiftUI

/// What to race on: its picture with the two of you as you stand now.
struct RaceChoice: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let picked: Bool
    let action: () -> Void

    var body: some View {
        let light = TrailLight(at: .now)
        return Button(action: action) {
            RacePicture(kind: kind, sides: sides)
                .padding(.top, kind == .workouts ? 44 : 0)
                .frame(height: 170)
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: RaceText.name(kind)).font(.topsetHeadline)
                        Text(verbatim: RaceText.rule(kind)).font(.topsetFootnote)
                    }
                    .modifier(OverTrail(light: kind == .distance ? light : nil))
                    .inFixedShape()
                    .padding(Space.s4)
                }
                .overlay(alignment: .topTrailing) {
                    if picked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.topsetTitle2)
                            .foregroundStyle(Palette.onAccent, Palette.accent)
                            .padding(Space.s3)
                    }
                }
                .cardSurface()
                .clipShape(.rect(cornerRadius: Radius.xl))
                .overlay {
                    if picked { RoundedRectangle(cornerRadius: Radius.xl).strokeBorder(Palette.accent, lineWidth: 3) }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .practiceRing(kind == .distance ? .race : nil, in: .rect(cornerRadius: Radius.xl))
        .padding(.horizontal, Space.s4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(RaceText.name(kind)). \(RaceText.rule(kind))"))
        .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
    }
}

/// Ink over the trail's sky, or the card's own ink.
private struct OverTrail: ViewModifier {
    let light: TrailLight?

    func body(content: Content) -> some View {
        if let light { content.trailInk(light) } else { content.foregroundStyle(Palette.ink) }
    }
}
