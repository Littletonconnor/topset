import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Every choice for a missed workout, from its row on Today: the week as
/// stacks of lifts, and what each choice does to it.
struct MissedDaySheet: View {
    let missed: MissedDay
    let onPick: (MissedDay.Fix) -> Void

    /// The best one until the lifter picks another.
    @State private var picked: String?

    /// Leaving it out is always one of them.
    private var choice: MissedDay.Choice {
        missed.choices.first { $0.id == picked } ?? missed.choices.first ?? .init(fix: .skip, near: nil, next: nil)
    }

    var body: some View {
        WeekChoiceSheet(
            title: MissedText.heading(missed), reason: MissedText.reason(missed),
            week: WeekStacks(
                MissedText.change(choice, of: missed), detail: MissedText.effect(choice, of: missed),
                pegs: Self.pegs(missed, choice: choice), move: Self.move(missed, choice: choice)),
            options: missed.choices.map { option in
                .init(
                    id: option.id, title: MissedText.choice(option.fix, today: missed.today),
                    detail: MissedText.why(option, of: missed))
            },
            selected: choice.id, button: MissedText.button(choice.fix)
        ) {
            picked = $0
        } onDone: {
            onPick(choice.fix)
        }
    }

    /// The week with the missed workout's lifts where the choice puts them,
    /// and an outline of it on the day it was missed.
    static func pegs(_ missed: MissedDay, choice: MissedDay.Choice) -> [WeekStacks.Peg] {
        missed.week.map { peg in
            // A workout moved here since stands in its place.
            let isGone = peg.date == missed.date && peg.lifts == 0
            var name = peg.name
            var lifts = peg.lifts
            var lands = false
            switch choice.fix {
            case .move(let date) where date == peg.date:
                (name, lifts, lands) = (missed.day.name, missed.day.prescriptions.count, true)
            case .join(let join) where join.date == peg.date:
                (lifts, lands) = (peg.lifts + join.lifts.count, true)
            case .skip where isGone: name = String(localized: "Skipped")
            default: break
            }
            return WeekStacks.Peg(
                letter: peg.date.formatted(.dateTime.weekday(.narrow)), lifts: lifts, isSolid: peg.isDone || lands,
                isToday: peg.date == missed.today, tag: name.map(MissedText.label),
                gone: isGone ? missed.day.prescriptions.count : 0)
        }
    }

    /// From the day it was planned to the day it lands on; nil when it is skipped.
    static func move(_ missed: MissedDay, choice: MissedDay.Choice) -> WeekStacks.Move? {
        let to: Date
        switch choice.fix {
        case .move(let date): to = date
        case .join(let join): to = join.date
        case .skip: return nil
        }
        guard let from = missed.week.firstIndex(where: { $0.date == missed.date }),
            let end = missed.week.firstIndex(where: { $0.date == to })
        else { return nil }
        return WeekStacks.Move(from: from, to: end)
    }
}
