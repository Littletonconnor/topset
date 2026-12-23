import DesignSystem
import SwiftUI

/// One member's line on a result page: a race's place, face, name, score once
/// it is shown, and under it their days, each filling as the replay reaches
/// it, or a duel's pace growing as the result lands.
struct ChallengeRevealRow: View {
    let line: ChallengeRevealText.Line
    let letters: [String]
    /// Days filled so far, left to right.
    let step: Int
    let landed: Bool
    /// The score and place are showing: at the landing, or a race's top
    /// three one by one before it.
    let shown: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s3) {
                if let place = line.place {
                    Text(verbatim: "\(place)")
                        .font(.topsetHeadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .frame(minWidth: 24)
                        .opacity(shown ? 1 : 0)
                        .motion(.fade, value: shown)
                }
                FriendFace(id: line.id, name: line.fullName, me: line.me, size: 32)
                SideBySide {
                    Text(verbatim: line.name)
                        .font(landed && line.won ? .topsetHeadline : .topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(1)
                } trailing: {
                    Text(verbatim: line.score)
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .opacity(shown ? 1 : 0)
                        .motion(.fade, value: shown)
                }
            }
            if let days = line.days { discs(days) }
            if let share = line.share { pace(share) }
        }
        .accessibilityElement(children: .combine)
    }

    /// A duel's pace as a bar, the faster one full, growing as the result lands.
    private func pace(_ share: Double) -> some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Palette.track)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(line.me ? Palette.accent : Palette.ink3)
                        .frame(width: proxy.size.width * (landed ? share : 0))
                        .motion(.layout, value: landed)
                }
        }
        .frame(height: 8)
        .padding(.leading, 32 + Space.s3)
        .accessibilityHidden(true)
    }

    /// One disc per day, filled for a day trained once the replay reaches it.
    private func discs(_ days: [Bool]) -> some View {
        HStack(spacing: Space.s1) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, trained in
                let filled = trained && index < step
                Text(verbatim: index < letters.count ? letters[index] : "")
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(filled ? Palette.onAccent : Palette.ink2)
                    .frame(width: 28, height: 28)
                    .background { Circle().fill(filled ? Palette.accent : Palette.track) }
                    .scaleEffect(filled || index >= step ? 1 : 0.9)
                    .motion(.tap, value: step)
            }
        }
        .inFixedShape()
        .padding(.leading, 32 + Space.s3)
        .accessibilityHidden(true)
    }
}
