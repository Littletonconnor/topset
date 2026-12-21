import DesignSystem
import SwiftUI

/// A goal's ending: everyone's planned days trained filling one bar, then a
/// check once the result lands on a goal reached.
struct ChallengeTogetherBar: View {
    let together: ChallengeRevealText.Together
    let landed: Bool

    private var share: Double {
        together.planned > 0 ? min(1, Double(together.trained) / Double(together.planned)) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s2) {
                Text(verbatim: "\(together.trained) of \(together.planned) days, together")
                    .font(.topsetHeadline)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Image(systemName: "checkmark.circle.fill")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.statusUp)
                    .opacity(landed && together.reached ? 1 : 0)
                    .scaleEffect(landed && together.reached ? 1 : 0.6)
                    .motion(.enter, value: landed)
                    .accessibilityHidden(!together.reached)
            }
            GeometryReader { proxy in
                Capsule()
                    .fill(Palette.track)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Palette.accent)
                            .frame(width: proxy.size.width * (landed ? share : 0))
                            .motion(.layout, value: landed)
                    }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
