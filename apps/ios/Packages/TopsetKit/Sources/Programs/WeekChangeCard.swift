import DesignSystem
import Store
import SwiftUI

/// The one change to make after a week: what it is about, what it does, one tap to make it and the other answer.
struct WeekChangeCard: View {
    private let words: WeekChangeText.Card
    private let take: () -> Void
    private let other: () -> Void

    init(_ words: WeekChangeText.Card, take: @escaping () -> Void, other: @escaping () -> Void) {
        self.words = words
        self.take = take
        self.other = other
    }

    /// The coach's fix for the one thing holding the lifter back.
    init(_ advice: CoachAdvice, take: @escaping () -> Void, why: @escaping () -> Void) {
        let fix = CoachText.fix(advice)
        self.init(
            WeekChangeText.Card(
                title: CoachText.title(advice.answer), detail: CoachText.detail(advice.answer), lift: advice.pictured,
                symbol: advice.symbol, change: fix.title, changeDetail: fix.detail, yes: CoachText.button(advice),
                other: String(localized: "See why")),
            take: take, other: why)
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: words.title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: words.detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                HStack(spacing: Space.s3) {
                    if let lift = words.lift {
                        ExerciseIcon(lift, size: 44)
                    } else {
                        RowIcon(words.symbol)
                    }
                    AnswerText(title: words.change, detail: words.changeDetail)
                }
                .accessibilityElement(children: .combine)
                ButtonPair {
                    Button(words.yes, action: take).buttonStyle(.pillProminent)
                    if let label = words.other { Button(label, action: other).buttonStyle(.pill) }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
