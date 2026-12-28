import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What Today has waiting for the lifter, a row each in `WaitingSection`.
extension WaitingItem {
    /// The account's session has ended here: until the lifter signs in, new workouts stay on this phone.
    static func signIn(open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "sign-in", title: String(localized: "Sign in again"),
            detail: String(localized: "New workouts are only on this iPhone until you do"),
            button: String(localized: "Sign in"), mark: symbol("person.crop.circle"), open: open)
    }

    /// How the week went, once it is ready and until it is opened; in a
    /// program's last week, what's next.
    static func week(_ review: WeeklyCheckIn, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "week", title: WeekText.title(review), detail: detail(review),
            button: review.asksWhatsNext ? String(localized: "Choose") : String(localized: "See"),
            mark: symbol(review.asksWhatsNext ? "arrow.forward.circle" : "calendar"), open: open)
    }

    /// A workout missed this week: the pill does the best thing about it, the row opens every choice.
    static func missed(_ missed: MissedDay, fix: @escaping () -> Void, choices: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "missed-day", title: MissedText.title(missed), detail: MissedText.detail(missed),
            button: MissedText.button(missed.best),
            mark: ExerciseIcon(missed.day.prescriptions.first?.exerciseID ?? "other", size: WaitingRow.mark),
            more: choices, open: fix)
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

    /// "Next week could go lighter" when the week has something to ask, else "2 lifts went up", or "Upper Lower ends Sunday" in its last week.
    static func detail(_ review: WeeklyCheckIn, now: Date = .now) -> String {
        if let change = review.change { return WeekChangeText.today(change) }
        guard let next = review.nextBlock else { return WeekText.headline(review) }
        return String(localized: "\(review.programName) ends \(next.endsText(now: now))")
    }

    private static func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.topsetSymbolCard)
            .foregroundStyle(Palette.ink2)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
