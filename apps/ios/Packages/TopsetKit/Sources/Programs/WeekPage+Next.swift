import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The week's last page: the one thing to do next week, or what a yes just did.
extension WeekPage {
    enum Ask {
        case advice(CoachAdvice)
        case change(WeekChange)
        case suggestion(CheckInHighlight)
        case taken(CoachMemory.Taken)
        case trouble(FixTrouble)
        case done(Done)
        case nothing
    }

    var ask: Ask {
        if let fixTrouble { return .trouble(fixTrouble) }
        if let fixTaken { return .taken(fixTaken) }
        if let done { return .done(done) }
        if let advice = review.advice { return .advice(advice) }
        if let change = review.change { return .change(change) }
        if let suggestion = review.suggestion { return .suggestion(suggestion) }
        return .nothing
    }

    func words(_ ask: Ask) -> NextStep {
        switch ask {
        case .advice(let advice): NextStep(advice, proof: review.proof, days: moreSets)
        case .change(let change): NextStep(change)
        case .suggestion(let item): NextStep(item, projected: projected(item.exerciseId))
        case .taken(let taken): NextStep(taken)
        case .done(let done): NextStep(title: done.text)
        case .trouble(.muted):
            NextStep(
                title: String(localized: "Notifications are off"),
                detail: String(
                    localized:
                        "Turn them on for Topset in your iPhone’s Settings, and the next bedtime can remind you."))
        case .trouble(.outdated):
            NextStep(
                title: String(localized: "Your program has changed"),
                detail: String(localized: "That change no longer fits it."))
        case .nothing: NextStep(review)
        }
    }

    /// The buttons under the question: its answers, or the way on with Undo beside it.
    /// - Parameter then: the page after this one, when there is one.
    @ViewBuilder
    func answers(_ ask: Ask, then: WeekStep?) -> some View {
        let words = words(ask)
        VStack(spacing: Space.s1) {
            if let why = words.why {
                Button(why) { showWhy(ask) }
                    .font(.topsetHeadline)
                    .foregroundStyle(.white)
                    .buttonStyle(.plain)
                    .frame(minHeight: HitTarget.min)
            }
            ButtonPair {
                if let yes = words.yes {
                    if let no = words.no { SecondaryButton("\(no)") { turnDown(ask) } }
                    PrimaryButton(yes, detail: nil) { take(ask) }.disabled(isTaking)
                } else {
                    if canUndo(ask) { SecondaryButton("Undo") { undo(ask) } }
                    onward(to: then)
                }
            }
        }
    }

    private func take(_ ask: Ask) {
        switch ask {
        case .advice(let advice): take(advice)
        case .change(let change): take(change)
        case .suggestion(let item): take(item)
        case .taken, .trouble, .done, .nothing: break
        }
    }

    private func showWhy(_ ask: Ask) {
        switch ask {
        case .advice: coaching = review
        case .change(let change): open(change)
        case .suggestion, .taken, .trouble, .done, .nothing: break
        }
    }

    private func canUndo(_ ask: Ask) -> Bool {
        switch ask {
        case .taken(let taken): canChange && ProgramBook(context: context).canUndo(taken)
        case .done(let done): done.entry != nil || done.taken?.canUndo == true
        case .advice, .change, .suggestion, .trouble, .nothing: false
        }
    }

    private func undo(_ ask: Ask) {
        switch ask {
        case .taken(let taken): undo(taken)
        case .done(let done):
            if let entry = done.entry { undo(entry) } else if let taken = done.taken { undo(taken) }
        case .advice, .change, .suggestion, .trouble, .nothing: break
        }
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
}
