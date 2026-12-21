import DesignSystem
import SwiftUI

/// One member's line on a result page: face, name, score once the result
/// lands, and under it their days, each filling as the replay reaches it.
struct ChallengeRevealRow: View {
    let line: ChallengeRevealText.Line
    let letters: [String]
    /// Days filled so far, left to right.
    let step: Int
    let landed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s3) {
                FriendFace(name: line.fullName, me: line.me, size: 32)
                Text(verbatim: line.name)
                    .font(landed && line.won ? .topsetHeadline : .topsetBody)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                Spacer(minLength: Space.s2)
                Text(verbatim: line.score)
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .opacity(landed ? 1 : 0)
                    .motion(.fade, value: landed)
            }
            if let days = line.days { discs(days) }
        }
        .accessibilityElement(children: .combine)
    }

    /// One disc per day, filled for a day trained once the replay reaches it.
    private func discs(_ days: [Bool]) -> some View {
        HStack(spacing: Space.s1) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, trained in
                let filled = trained && index < step
                Text(verbatim: index < letters.count ? letters[index] : "")
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(filled ? Palette.onAccent : Palette.ink3)
                    .frame(width: 28, height: 28)
                    .background { Circle().fill(filled ? Palette.accent : Palette.track) }
                    .scaleEffect(filled || index >= step ? 1 : 0.9)
                    .motion(.tap, value: step)
            }
        }
        .padding(.leading, 32 + Space.s3)
        .accessibilityHidden(true)
    }
}
