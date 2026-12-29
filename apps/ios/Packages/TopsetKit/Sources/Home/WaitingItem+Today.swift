import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What Today has waiting for the lifter, a card each in `WaitingSection`.
extension WaitingItem {
    /// The account's session has ended here: until the lifter signs in, new workouts stay on this phone.
    /// - Parameter name: the lifter's, for their face.
    static func signIn(name: String, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "sign-in", title: String(localized: "Sign in again"),
            detail: String(localized: "New workouts are only on this iPhone until you do"),
            button: String(localized: "Sign in"),
            picture: .person { FriendFace(id: "me", name: name, me: true, size: $0, color: .blue) }, hiddenDays: 7,
            open: open)
    }

    /// This build is older than the server still works well with. Everything on the phone goes on working.
    static func update(open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "update", title: String(localized: "Update Topset"),
            detail: String(localized: "Get the newest version to see everything from your friends"),
            button: String(localized: "Update"),
            picture: .person { StackMark(size: $0 * 0.7).frame(width: $0, height: $0) }, hiddenDays: 7,
            open: open)
    }

    /// How the week went, once it is ready and until it is opened; in a
    /// program's last week, what's next.
    static func week(_ review: WeeklyCheckIn, open: @escaping () -> Void) -> WaitingItem {
        let lift = review.change.flatMap { WeekChangeText.card($0).lift } ?? review.gains.first?.exerciseID
        return WaitingItem(
            id: "week-\(review.programID)-\(review.week)", title: WeekText.title(review), detail: detail(review),
            button: review.asksWhatsNext ? String(localized: "Choose") : String(localized: "See"),
            picture: .lift(lift ?? review.goals.first?.exerciseID ?? "back-squat"), open: open)
    }

    /// A workout missed this week: the button does the best thing about it, the card opens every choice.
    static func missed(_ missed: MissedDay, fix: @escaping () -> Void, choices: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "missed-\(missed.id)-\(LocalDate.string(for: missed.date))", title: MissedText.title(missed),
            detail: MissedText.detail(missed),
            button: MissedText.button(missed.best),
            picture: .lift(missed.day.prescriptions.first?.exerciseID ?? "back-squat"),
            more: choices, open: fix)
    }

    /// Whether to remind before the usual start, asked once.
    static func reminder(_ usual: UsualStart, turnOn: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "reminder", title: ReminderText.question(usual), detail: ReminderText.why(usual),
            button: String(localized: "Remind me"),
            picture: .clock(minutes: UsualStart.reminder(for: usual.weekday)), open: turnOn)
    }

    /// A lift on hold, once its days are up: better, or not yet.
    static func sore(_ lift: SoreLift, notYet: @escaping () -> Void, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "sore-\(lift.id)", title: SoreText.question(lift), detail: String(localized: "Bring \(lift.name) back"),
            button: String(localized: "Yes"), picture: .lift(lift.id), hiddenDays: WayBack.days,
            decline: .init(String(localized: "No"), action: notYet), open: open)
    }

    /// A week missed on the way to a max day, or a tested lift that hurts: whether to move the day a week.
    static func maxDay(_ ask: MaxDayAsk, keep: @escaping () -> Void, move: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "max-day", title: MaxDayText.question, detail: MaxDayText.why(ask),
            button: String(localized: "Move it"), picture: .days(from: ask.run.date, to: ask.laterDate), hiddenDays: 7,
            decline: .init(String(localized: "Keep it"), action: keep), open: move)
    }

    /// An AI's draft: its name, who wrote it and what it is.
    static func draft(_ draft: Proposal, open: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: draft.id, title: draft.cardTitle, detail: "\(draft.authorName) · \(draft.cardKind)",
            button: String(localized: "Review"),
            picture: .lift(draft.cardLift ?? "deadlift"), client: draft.authorName.lowercased(), open: open)
    }

    /// "Next week could go lighter" when the week has something to ask, else "2 lifts went up", or "Upper Lower ends
    /// Sunday" in its last week.
    static func detail(_ review: WeeklyCheckIn, now: Date = .now) -> String {
        if let change = review.change { return WeekChangeText.today(change) }
        guard let next = review.nextBlock else { return WeekText.headline(review) }
        return String(localized: "\(review.programName) ends \(next.endsText(now: now))")
    }
}
