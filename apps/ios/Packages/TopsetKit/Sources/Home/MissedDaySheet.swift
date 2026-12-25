import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Every choice for a missed workout, from its row on Today: the week as
/// stacks of lifts, where the workout would land, and one button that does it.
struct MissedDaySheet: View {
    let missed: MissedDay
    let onPick: (MissedDay.Fix) -> Void

    @Environment(\.dismiss) private var dismiss
    /// The best one until the lifter picks another.
    @State private var picked: String?

    private var choice: MissedDay.Choice? { missed.choices.first { $0.id == picked } ?? missed.choices.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    WeekStacks(Self.pegs(missed, choice: choice), move: Self.move(missed, choice: choice))
                        .clipShape(.rect(cornerRadius: Radius.xl))
                    choices
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: missed.day.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                if let choice {
                    PrimaryButton(MissedText.button(choice.fix), detail: nil) {
                        dismiss()
                        onPick(choice.fix)
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
                }
            }
            .cue(.selection, trigger: picked)
        }
        .presentationDetents([.large])
    }

    private var choices: some View {
        VStack(spacing: 0) {
            ForEach(missed.choices) { option in
                if option.id != missed.choices.first?.id { Divider().padding(.leading, Space.s4) }
                ChoiceRow(
                    MissedText.choice(option.fix, today: missed.today), detail: MissedText.why(option),
                    badge: option.id == missed.choices.first?.id ? String(localized: "Best") : nil,
                    isSelected: option.id == choice?.id
                ) {
                    Motion.animate(.layout) { picked = option.id }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
        }
        .cardSurface()
    }

    /// The week with the missed workout's lifts where the choice puts them.
    static func pegs(_ missed: MissedDay, choice: MissedDay.Choice?) -> [WeekStacks.Peg] {
        missed.week.map { peg in
            var lifts = peg.lifts
            var lands = false
            switch choice?.fix {
            case .move(let date) where date == peg.date:
                (lifts, lands) = (missed.day.prescriptions.count, true)
            case .join(let join) where join.date == peg.date:
                (lifts, lands) = (peg.lifts + join.lifts.count, true)
            default: break
            }
            return WeekStacks.Peg(
                letter: peg.date.formatted(.dateTime.weekday(.narrow)), lifts: lifts, isSolid: peg.isDone || lands,
                isToday: peg.date == missed.today)
        }
    }

    /// From the day it was planned to the day it lands on; nil when it is skipped.
    static func move(_ missed: MissedDay, choice: MissedDay.Choice?) -> WeekStacks.Move? {
        let to: Date
        switch choice?.fix {
        case .move(let date): to = date
        case .join(let join): to = join.date
        case .skip, nil: return nil
        }
        guard let from = missed.week.firstIndex(where: { $0.date == missed.date }),
            let end = missed.week.firstIndex(where: { $0.date == to })
        else { return nil }
        return WeekStacks.Move(from: from, to: end)
    }
}
