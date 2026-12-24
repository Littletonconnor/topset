import DesignSystem
import SwiftUI

/// What a challenge is on: its picture with the two of you as you stand now,
/// or for all cardio the lifter on a bike, since a friend's minutes show once it starts.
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

    /// The words stand on the sky, or over the two lines.
    @ViewBuilder
    private var picture: some View {
        switch kind {
        case .workouts, .distance:
            RacePicture(kind: kind, sides: sides, faceSize: 32)
                .frame(height: 160)
                .overlay(alignment: .topLeading) { words.trailInk(TrailLight(at: .now)).inFixedShape() }
        case .minutes:
            LiftScene("spin-bike", light: TrailLight(at: .now), across: 0.76)
                .frame(height: 160)
                .overlay(alignment: .topLeading) { words.trailInk(TrailLight(at: .now)).inFixedShape() }
        case .lift:
            VStack(alignment: .leading, spacing: 0) {
                words.foregroundStyle(Palette.ink)
                RacePicture(kind: kind, sides: sides, faceSize: 32).frame(height: 96)
            }
        }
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
