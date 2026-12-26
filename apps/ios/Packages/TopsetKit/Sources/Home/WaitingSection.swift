import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Waiting on you: everything that needs the lifter's answer, in one list
/// under Today's card. How last week went, a lighter week, an AI's drafts, and what a
/// friend asked. Three rows show and a tap shows the rest, so a busy day never
/// buries what is under it. Home leaves the section out with nothing waiting.
struct WaitingSection: View {
    /// Rows before Show more takes over.
    static let shown = 3

    let items: [WaitingItem]

    @State private var showsAll = false

    /// How many rows Show more holds back.
    static func hidden(of count: Int, showsAll: Bool) -> Int {
        showsAll ? 0 : max(0, count - shown)
    }

    var body: some View {
        if !items.isEmpty {
            let hidden = Self.hidden(of: items.count, showsAll: showsAll)
            TitledSection("Waiting on you") {
                VStack(spacing: 0) {
                    ForEach(items.dropLast(hidden)) { item in
                        if item.id != items.first?.id { divider }
                        WaitingRow(item)
                    }
                    if hidden > 0 {
                        divider
                        Button {
                            Motion.animate(.layout) { showsAll = true }
                        } label: {
                            Text("Show \(hidden) more").font(.topsetCallout.weight(.semibold)).foregroundStyle(.tint)
                                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
        }
    }

    /// Starts under the words, past the mark.
    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + WaitingRow.mark + Space.s3)
    }
}

extension WaitingItem {
    /// How last week went, until it is opened or a week has passed; in a
    /// program's last week, what's next.
    static func week(_ review: WeeklyCheckIn, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "week", title: title(review), detail: detail(review),
            button: review.asksWhatsNext ? String(localized: "Choose") : String(localized: "See"),
            mark: symbol(review.asksWhatsNext ? "arrow.forward.circle" : "calendar"), open: open)
    }

    /// The one thing to fix after last week, until it is answered or a week has passed.
    static func coach(_ advice: CoachAdvice, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "coach", title: CoachText.title(advice.answer), detail: CoachText.detail(advice.answer),
            button: String(localized: "See"),
            mark: Group {
                if let lift = advice.problemLift {
                    ExerciseIcon(lift, size: WaitingRow.mark)
                } else {
                    symbol(advice.symbol)
                }
            }, open: open)
    }

    /// A week with nothing to change, until it is opened or a week has passed.
    static func steady(_ steady: CoachSteady, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "steady", title: CoachText.steadyTitle, detail: CoachText.steadyDetail(steady),
            button: String(localized: "See"), mark: symbol("checkmark.circle"), open: open)
    }

    /// A workout missed this week: the pill does the best thing about it, the row opens every choice.
    static func missed(_ missed: MissedDay, fix: @escaping () -> Void, choices: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "missed-day", title: MissedText.title(missed), detail: MissedText.detail(missed),
            button: MissedText.button(missed.best),
            mark: ExerciseIcon(missed.day.prescriptions.first?.exerciseID ?? "other", size: WaitingRow.mark),
            more: choices, open: fix)
    }

    /// A lighter week to take after two lifts stalled.
    static func lighterWeek(_ offer: EarlyDeload, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "lighter-week", title: String(localized: "Take a lighter week"), detail: offer.count,
            button: String(localized: "See"), mark: symbol("arrow.down.right"), open: open)
    }

    /// What six weeks of extra sets did for a muscle.
    static func bringUp(_ run: BringUpRun, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "bring-up", title: BringUpText.progress(run), detail: BringUpText.detail(run),
            button: String(localized: "See"),
            mark: ExerciseIcon(run.muscles.first?.liftID ?? "", size: WaitingRow.mark), open: open)
    }

    /// The number of sets a muscle did best on.
    static func ownSets(_ find: OwnSetsFind, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "own-sets", title: OwnSetsText.title(find), detail: OwnSetsText.detail(find),
            button: String(localized: "See"), mark: ExerciseIcon(find.own.exerciseID, size: WaitingRow.mark),
            open: open)
    }

    /// Maxes ready to step up after the weeks they held for.
    static func maxSteps(_ steps: MaxSteps, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "max-steps", title: MaxText.title(steps), detail: MaxText.detail(steps),
            button: String(localized: "See"), mark: ExerciseIcon(steps.lead?.id ?? "", size: WaitingRow.mark),
            open: open)
    }

    /// Body weight off its pace, a goal that is over, or the offer of one.
    static func weight(_ ask: WeightAsk, open: @escaping () -> Void) -> WaitingItem {
        let words: (title: String, detail: String) =
            switch ask {
            case .offer:
                (
                    String(localized: "What should your weight do?"),
                    String(localized: "Gain, hold or lose, at a good pace")
                )
            case .off(let read): (WeightGoalText.off(read), WeightGoalText.proof(read))
            case .done(let read): WeightGoalText.done(read)
            }
        return WaitingItem(
            id: "weight", title: words.title, detail: words.detail,
            button: ask.isOff ? String(localized: "See") : String(localized: "Pick"), mark: symbol("scalemass"),
            open: open)
    }

    /// Whether to remind before the usual start, asked once.
    static func reminder(_ usual: UsualStart, turnOn: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "reminder", title: ReminderText.question(usual), detail: ReminderText.why(usual),
            button: String(localized: "Remind me"), mark: symbol("bell"), open: turnOn)
    }

    /// A lift on hold, once its days are up: better, or not yet.
    static func sore(_ lift: SoreLift, notYet: @escaping () -> Void, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "sore", title: SoreText.question(lift), detail: String(localized: "Bring \(lift.name) back"),
            button: String(localized: "Yes"), mark: ExerciseIcon(lift.id, size: WaitingRow.mark),
            decline: .init(String(localized: "No"), action: notYet), open: open)
    }

    /// A week missed on the way to a max day, or a tested lift that hurts: whether to move the day a week.
    static func maxDay(_ ask: MaxDayAsk, keep: @escaping () -> Void, move: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "max-day", title: MaxDayText.question, detail: MaxDayText.why(ask),
            button: String(localized: "Move it"), picture: DayMove(from: ask.run.date, to: ask.laterDate),
            decline: .init(String(localized: "Keep it"), action: keep), open: move)
    }

    /// An AI's draft: its name, who wrote it and what it is.
    static func draft(_ draft: Proposal, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: draft.id, title: draft.cardTitle, detail: "\(draft.authorName) · \(draft.cardKind)",
            button: String(localized: "Review"),
            mark: AIMark(client: draft.authorName.lowercased(), size: WaitingRow.mark), open: open)
    }

    /// "How week 3 went", or "What's next?" in the program's last week.
    static func title(_ review: WeeklyCheckIn) -> String {
        review.asksWhatsNext
            ? String(localized: "What’s next?") : String(localized: "How week \(review.week) went")
    }

    /// "4 of 4 workouts · 1 suggestion", or "Upper Lower ends Sunday" in its last week.
    static func detail(_ review: WeeklyCheckIn, now: Date = .now) -> String {
        guard let next = review.nextBlock else { return review.summary }
        return String(localized: "\(review.programName) ends \(next.endsText(now: now))")
    }

    private static func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.topsetSymbolCard)
            .foregroundStyle(Palette.ink2)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
