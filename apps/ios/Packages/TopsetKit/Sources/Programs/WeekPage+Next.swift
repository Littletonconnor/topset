import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The week page's last section: the one thing to do next week.
extension WeekPage {
    @ViewBuilder var nextWeek: some View {
        TitledSection(review.isNextUnderWay && review.hasProgram ? "This week" : "Next week") {
            if let fixTaken { takenNotice(fixTaken) }
            if fixTrouble == .muted {
                Notice(
                    .attention, title: Text("Notifications are off"),
                    detail: Text(
                        "Turn them on for Topset in your iPhone’s Settings, and the next bedtime can remind you."))
            } else if fixTrouble == .outdated {
                Notice(
                    .attention, title: Text("Your program has changed"),
                    detail: Text("That fix no longer fits it."))
            }
            if let done { doneNotice(done) }
            if fixTaken == nil, done == nil, fixTrouble == nil { oneThing }
        }
    }

    @ViewBuilder private var oneThing: some View {
        if let advice = review.advice {
            CoachFixCard(advice, take: { take(advice) }, why: { coaching = review }).disabled(isTaking)
        } else if let suggestion = review.suggestion {
            SuggestionCard(
                text: CheckInText.suggestion(suggestion, projected: projected(suggestion.exerciseId)),
                take: { take(suggestion) }, dismiss: { answer(true) })
        } else {
            NextWeekRow(NextWeekWords(review))
        }
    }

    /// What the coach's fix did, and the set that will show it worked. It stays with the week.
    private func takenNotice(_ taken: CoachMemory.Taken) -> some View {
        let words = CoachText.done(taken)
        return Notice(
            .info, systemImage: "checkmark.circle", title: Text(verbatim: words.title),
            detail: words.detail.map { Text(verbatim: $0) }
        ) {
            if canChange, ProgramBook(context: context).canUndo(taken) {
                Button("Undo") { undo(taken) }.buttonStyle(.pill)
            }
        }
    }

    private func doneNotice(_ done: Done) -> some View {
        Notice(.info, systemImage: "checkmark.circle", title: Text(verbatim: done.text)) {
            if let entry = done.entry {
                Button("Undo") { undo(entry) }.buttonStyle(.pill)
            }
        }
    }
}

/// The one thing holding the lifter back: what it is, the change that fixes it, one tap to make it and why.
struct CoachFixCard: View {
    private let advice: CoachAdvice
    private let take: () -> Void
    private let why: () -> Void

    init(_ advice: CoachAdvice, take: @escaping () -> Void, why: @escaping () -> Void) {
        self.advice = advice
        self.take = take
        self.why = why
    }

    var body: some View {
        let fix = CoachText.fix(advice)
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: CoachText.title(advice.answer)).font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: CoachText.detail(advice.answer)).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
                HStack(spacing: Space.s3) {
                    if let lift = advice.pictured {
                        ExerciseIcon(lift, size: 44)
                    } else {
                        RowIcon(advice.symbol)
                    }
                    AnswerText(title: fix.title, detail: fix.detail)
                }
                .accessibilityElement(children: .combine)
                ButtonPair {
                    Button(CoachText.button(advice), action: take).buttonStyle(.pillProminent)
                    Button("See why", action: why).buttonStyle(.pill)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// The one change worth making after a week: what to do, why, and two answers.
struct SuggestionCard: View {
    let text: CheckInText.Suggestion
    let take: () -> Void
    let dismiss: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: text.title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: text.detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                HStack(spacing: Space.s2) {
                    Button(text.button, action: take).buttonStyle(.pillProminent)
                    Button("Not now", action: dismiss).buttonStyle(.pill)
                }
                .padding(.top, Space.s1)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// What to do next week when nothing needs changing.
struct NextWeekRow: View {
    private let words: NextWeekWords

    init(_ words: NextWeekWords) {
        self.words = words
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            if let lift = words.lift {
                ExerciseIcon(lift, size: 44)
            } else {
                RowIcon(words.symbol, tint: words.isGood ? Palette.statusUp : nil)
            }
            AnswerText(title: words.title, detail: words.detail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}
