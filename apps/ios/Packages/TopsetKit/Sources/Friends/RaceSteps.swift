import DesignSystem
import SwiftUI

/// How a challenge goes in three numbered steps, the last one a flag: how it is
/// won. For a deck of cards, what each suit means sits under the first.
struct RaceSteps: View {
    let kind: Race.Kind
    let aim: RaceAim
    let isGroup: Bool

    var body: some View {
        let steps = RaceText.steps(kind, aim: aim, isGroup: isGroup)
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                let isLast = index == steps.count - 1
                HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                    if isLast { StepNumber.finish } else { StepNumber(index + 1, quiet: true) }
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: step)
                            .font(isLast ? .topsetHeadline : .topsetBody)
                            .foregroundStyle(Palette.ink)
                        if kind == .deck, index == 0 { SuitKey() }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "♥ Push-ups", "♠ Squats", two and two.
private struct SuitKey: View {
    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 112), spacing: Space.s3, alignment: .leading)], alignment: .leading,
            spacing: Space.s1
        ) {
            ForEach(PlayingCard.Suit.allCases, id: \.self) { suit in
                Label {
                    Text(verbatim: DeckText.moves(suit).capitalizedFirst)
                } icon: {
                    Image(systemName: suit.symbol)
                        .foregroundStyle(suit.isRed ? Palette.plateRed : Palette.ink)
                        .accessibilityHidden(true)
                }
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
    }
}
