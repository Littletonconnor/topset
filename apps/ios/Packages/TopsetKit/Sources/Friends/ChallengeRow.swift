import Contracts
import DesignSystem
import Store
import SwiftUI

/// One challenge as a row, the same shape for every kind and moment: a lead
/// (the lift's drawing, the friend's face or the kind's glyph), what and with
/// whom, and the time left beside one small graphic of the score, or the score
/// in words where there is no graphic.
struct ChallengeRow: View {
    let challenge: ChallengeRecord
    let today: String

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            lead
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: ChallengeRowText.title(challenge))
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
                Text(verbatim: ChallengeRowText.detail(challenge, today: today, besideGraphic: showsGraphic))
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .maxLines(1)
                    .accessibilityLabel(Text(verbatim: ChallengeRowText.detail(challenge, today: today)))
            }
            Spacer(minLength: Space.s2)
            if showsGraphic { graphic }
        }
        .padding(.leading, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }

    /// Words say the score at the largest sizes, where they need the width,
    /// and before there is anything to draw.
    private var showsGraphic: Bool { !typeSize.isAccessibilitySize && ChallengeRowText.hasGraphic(challenge) }

    @ViewBuilder
    private var lead: some View {
        let others = challenge.members.filter { !$0.me }
        if challenge.kind == .duel, let lift = challenge.exerciseID {
            ExerciseIcon(lift, size: 40)
        } else if challenge.kind.isPair, let other = others.first {
            FriendFace(id: other.athleteID, name: other.displayName)
        } else {
            ChallengeGlyph(kind: challenge.kind)
        }
    }

    @ViewBuilder
    private var graphic: some View {
        if let bars = ChallengeRowText.bars(challenge) {
            VStack(spacing: 3) {
                Bar(fill: bars.mine, tint: Palette.accent)
                Bar(fill: bars.theirs, tint: Palette.ink3)
            }
            .frame(width: 48)
            .accessibilityHidden(true)
        } else if let fill = ChallengeRowText.fill(challenge) {
            Bar(fill: fill, tint: Palette.accent).frame(width: 48).accessibilityHidden(true)
        }
    }

    private struct Bar: View {
        let fill: Double
        let tint: Color

        var body: some View {
            Capsule()
                .fill(Palette.fillControl)
                .frame(height: 4)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(tint).frame(width: proxy.size.width * fill)
                    }
                }
        }
    }
}

/// A kind's glyph on a rounded tile, for rows and the start sheet.
struct ChallengeGlyph: View {
    let kind: ChallengeKind

    var body: some View {
        Image(systemName: ChallengeGuide.symbol(kind))
            .font(.topsetBody)
            .inFixedShape()
            .foregroundStyle(Palette.accent)
            .frame(width: 40, height: 40)
            .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            .accessibilityHidden(true)
    }
}
