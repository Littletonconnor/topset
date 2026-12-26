import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Every choice for a leg day too close to a run, from its row on Today: the
/// week from the run on, where leg day would land, and one button that does it.
struct LegsAfterRunSheet: View {
    let legs: LegsAfterRun
    let onPick: (LegsAfterRun.Fix) -> Void

    @Environment(\.dismiss) private var dismiss
    /// The best one until the lifter picks another.
    @State private var picked: String?

    private var fix: LegsAfterRun.Fix { legs.fixes.first { $0.id == picked } ?? legs.best }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    // On any days no workout has a date to draw.
                    if !legs.pegs.isEmpty {
                        WeekStacks(Self.pegs(legs, fix: fix), move: Self.move(legs, fix: fix))
                            .clipShape(.rect(cornerRadius: Radius.xl))
                    }
                    choices
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: LegsText.heading(legs)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(LegsText.button(fix), detail: nil) {
                    dismiss()
                    onPick(fix)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
            .cue(.selection, trigger: picked)
        }
        .presentationDetents([.large])
    }

    private var choices: some View {
        VStack(spacing: 0) {
            ForEach(legs.fixes) { option in
                if option.id != legs.best.id { Divider().padding(.leading, Space.s4) }
                ChoiceRow(
                    LegsText.choice(option, of: legs), detail: LegsText.why(option, of: legs),
                    badge: option.id == legs.best.id && legs.fixes.count > 1 ? String(localized: "Best") : nil,
                    isSelected: option.id == fix.id
                ) {
                    Motion.animate(.layout) { picked = option.id }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
        }
        .cardSurface()
    }

    /// The week with leg day where the choice puts it, the days it changes solid.
    static func pegs(_ legs: LegsAfterRun, fix: LegsAfterRun.Fix) -> [WeekStacks.Peg] {
        var week = legs.pegs
        var changed: Set<Int> = []
        if let (from, to) = places(legs, fix: fix) {
            let (leaves, joins) = (week[from], week[to])
            week[from] = joins.on(leaves)
            week[to] = leaves.on(joins)
            changed = joins.lifts > 0 ? [from, to] : [to]
        } else if let stays = week.firstIndex(where: { $0.date == legs.date }) {
            changed = [stays]
        }
        return week.enumerated().map { index, peg in
            WeekStacks.Peg(
                letter: peg.date.formatted(.dateTime.weekday(.narrow)), lifts: peg.lifts,
                isSolid: peg.isDone || changed.contains(index), isToday: peg.date == legs.today,
                tag: peg.hasLegs ? String(localized: "Legs") : nil, hasRun: peg.hasRun)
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
        LegsAfterRun.Peg(date: other.date, lifts: lifts, hasLegs: hasLegs, isDone: isDone, hasRun: other.hasRun)
    }
}
