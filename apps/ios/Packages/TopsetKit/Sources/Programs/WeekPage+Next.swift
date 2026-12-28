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
                outdatedNotice
            }
            if let done { doneNotice(done) }
            if fixTaken == nil, done == nil, fixTrouble == nil { oneThing }
        }
    }

    @ViewBuilder private var oneThing: some View {
        if let advice = review.advice {
            WeekChangeCard(advice, take: { take(advice) }, why: { coaching = review }).disabled(isTaking)
        } else if let change = review.change {
            card(change)
        } else if let suggestion = review.suggestion {
            SuggestionCard(
                text: CheckInText.suggestion(suggestion, projected: projected(suggestion.exerciseId)),
                take: { take(suggestion) }, dismiss: { answer(true) })
        } else {
            NextWeekRow(NextWeekWords(review))
        }
    }

    /// New maxes for the next run, asked in the program's last week above what's next.
    @ViewBuilder var newMaxes: some View {
        if review.change != nil || done != nil || fixTrouble != nil {
            TitledSection("Your maxes") {
                if fixTrouble != nil {
                    outdatedNotice
                } else if let done {
                    doneNotice(done)
                } else if let change = review.change {
                    card(change)
                }
            }
        }
    }

    private func card(_ change: WeekChange) -> some View {
        WeekChangeCard(WeekChangeText.card(change), take: { take(change) }, other: { other(change) })
    }

    private var outdatedNotice: some View {
        Notice(
            .attention, title: Text("Your program has changed"),
            detail: Text("That change no longer fits it."))
    }

    /// The page behind a question's second button: the proof, and every choice.
    @ViewBuilder
    func page(for look: ChangeLook) -> some View {
        switch look.change {
        case .maxes(let steps): MaxStepsScreen(steps: steps) { self.look = nil }
        case .evenSets(let end): BringUpFlow(programID: end.run.programID) { self.look = nil }
        case .ownSets(let find): OwnSetsScreen(find: find) { _ in self.look = nil }
        case .lighter, .weight: EmptyView()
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
            } else if let taken = done.taken, taken.canUndo {
                Button("Undo") { undo(taken) }.buttonStyle(.pill)
            }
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
