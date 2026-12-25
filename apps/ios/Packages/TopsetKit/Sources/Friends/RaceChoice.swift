import DesignSystem
import SwiftUI

/// What a challenge is: its picture with everyone picked as they stand this week, or
/// at the start for one lift and all cardio, since a friend's show once it is on.
struct RaceChoice: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let picked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            picture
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(RaceText.name(kind)). \(RaceText.rule(kind))"))
        .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
    }

    private var picture: some View {
        let light = TrailLight(at: .now)
        return RacePicture(kind: kind, sides: sides, ready: kind == .workouts || kind == .distance, light: light)
            .frame(height: 160)
            .overlay(alignment: .topLeading) { words.trailInk(light).inFixedShape() }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: RaceText.name(kind)).font(.topsetHeadline)
            Text(verbatim: RaceText.rule(kind)).font(.topsetFootnote)
        }
        .multilineTextAlignment(.leading)
        .padding(Space.s4)
        // Clear of the check on the picked one.
        .padding(.trailing, Space.s6)
    }
}
