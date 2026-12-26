import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Every choice for a leg day too close to a run, from its row on Today: the
/// week from the run on, and what each choice does to it.
struct LegsAfterRunSheet: View {
    let legs: LegsAfterRun
    let onPick: (LegsAfterRun.Fix) -> Void

    /// The best one until the lifter picks another.
    @State private var picked: String?

    private var fix: LegsAfterRun.Fix { legs.fixes.first { $0.id == picked } ?? legs.best }

    var body: some View {
        WeekChoiceSheet(
            title: LegsText.heading(legs), reason: LegsText.reason(legs),
            // On any days no workout has a date to draw.
            week: legs.pegs.isEmpty
                ? nil
                : WeekStacks(
                    LegsText.change(fix, of: legs), detail: LegsText.effect(fix, of: legs),
                    pegs: Self.pegs(legs, fix: fix), move: Self.move(legs, fix: fix)),
            options: legs.fixes.map { option in
                .init(
                    id: option.id, title: LegsText.choice(option, of: legs), detail: LegsText.why(option, of: legs))
            },
            selected: fix.id, button: LegsText.sheetButton(fix)
        ) {
            picked = $0
        } onDone: {
            onPick(fix)
        }
    }

    /// The week with leg day where the choice puts it, the days it changes
    /// solid and the sets it drops as outlines.
    static func pegs(_ legs: LegsAfterRun, fix: LegsAfterRun.Fix) -> [WeekStacks.Peg] {
        var week = legs.pegs
        var changed: Set<Int> = []
        var cut = 0
        if let (from, to) = places(legs, fix: fix) {
            let (leaves, joins) = (week[from], week[to])
            week[from] = joins.on(leaves)
            week[to] = leaves.on(joins)
            changed = joins.lifts > 0 ? [from, to] : [to]
        } else if let stays = week.firstIndex(where: { $0.date == legs.date }) {
            changed = [stays]
            cut = fix == .fewerSets ? legs.liftsCut : 0
        }
        return week.enumerated().map { index, peg in
            let gone = peg.date == legs.date ? cut : 0
            return WeekStacks.Peg(
                letter: peg.date.formatted(.dateTime.weekday(.narrow)), lifts: peg.lifts - gone,
                isSolid: peg.isDone || changed.contains(index), isToday: peg.date == legs.today,
                tag: peg.hasLegs ? String(localized: "Legs") : peg.name.map(MissedText.label), hasRun: peg.hasRun,
                gone: gone)
        }
    }

    /// From leg day to where it lands, both ways for a trade; nil when it stays.
    static func move(_ legs: LegsAfterRun, fix: LegsAfterRun.Fix) -> WeekStacks.Move? {
        places(legs, fix: fix).map { from, to in
            WeekStacks.Move(from: from, to: to, isTrade: legs.pegs[to].lifts > 0)
        }
    }

    private static func places(_ legs: LegsAfterRun, fix: LegsAfterRun.Fix) -> (from: Int, to: Int)? {
        switch fix {
        case .move(let date, _), .everyWeek(let date, _):
            guard let from = legs.pegs.firstIndex(where: { $0.date == legs.date }),
                let to = legs.pegs.firstIndex(where: { $0.date == date })
            else { return nil }
            return (from, to)
        case .first, .fewerSets: return nil
        }
    }
}

extension LegsAfterRun.Peg {
    /// This day's workout on another's date, which keeps its own run.
    fileprivate func on(_ other: LegsAfterRun.Peg) -> LegsAfterRun.Peg {
        LegsAfterRun.Peg(
            date: other.date, lifts: lifts, name: name, hasLegs: hasLegs, isDone: isDone, hasRun: other.hasRun)
    }
}
