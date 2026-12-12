import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The progress cards: counts, the climb toward the next milestone, weight and reps.
extension ExerciseScreen {
    /// Change, new bests and sessions in the window, History's counts card.
    func stats(_ steps: [ExerciseHistory.Step], history: ExerciseHistory) -> some View {
        let change = ((steps.last?.e1rmLb ?? 0) - (steps.first?.e1rmLb ?? 0)).rounded()
        let since = steps.first?.date.formatted(.dateTime.day().month(.abbreviated)) ?? ""
        let prs = steps.dropFirst().filter(\.isPR).count
        return StatCells(cells: [
            .init(
                value: change == 0 ? "0" : "\(change > 0 ? "+" : "−")\(poundsText(abs(change)))",
                label: "lb since \(since)", accent: change > 0),
            .init(value: "\(prs)", label: prs == 1 ? "New best" : "New bests"),
            .init(value: "\(steps.count)", label: "Sessions"),
        ])
    }

    /// The climb toward the next milestone. Three sessions draw the chart,
    /// two are a then-and-now, one is a starting line with what beats it.
    func climb(_ history: ExerciseHistory, steps: [ExerciseHistory.Step]) -> some View {
        let best = steps.last?.bestLb ?? history.bestE1RMLb ?? 0
        let milestone = Milestone.next(above: best, loading: loading)
        return VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel(verbatim: "Toward \(poundsText(milestone.loadLb))")
            if steps.count >= 3 {
                ClimbChart(history: history, steps: steps, milestone: milestone)
                Text("Your best so far only steps up. Dots are sessions; ringed dots are new bests.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            } else if steps.count == 2, let first = steps.first, let last = steps.last {
                ThenNowBars(first: first, last: last, history: history)
            } else if steps.isEmpty {
                Text("No sessions in this window. Pick a longer one.")
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
            } else {
                Text(verbatim: nextTimeText(history))
                    .font(.topsetCallout).foregroundStyle(Palette.ink)
            }
            Picker("Period", selection: $period) {
                ForEach(Period.allCases) { Text(verbatim: $0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    /// "Your chart starts next session. Beat today with 250 × 5."
    func nextTimeText(_ history: ExerciseHistory) -> String {
        let working = history.latest?.sets.filter { $0.type != .warmup } ?? []
        guard let top = working.max(by: { ($0.loadLb ?? 0) < ($1.loadLb ?? 0) }),
            let load = top.loadLb, let reps = top.reps
        else { return "Your chart starts next session." }
        return "Your chart starts next session. Beat today with \(poundsText(load)) × \(reps + 1)."
    }

    /// Working weight and reps per set, once there are three sessions to compare.
    @ViewBuilder
    func weightAndReps(_ work: [ExerciseHistory.Work]) -> some View {
        if work.count >= 3, let last = work.last {
            let previous = work[work.count - 2]
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Weight and reps")
                Text(verbatim: Self.workSentence(last: last, previous: previous))
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                WeightRepsChart(work: work)
            }
            .padding(Space.s4)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }

    /// "250 lb for 18 reps, 2 more than last time.", or "Up to 250 lb, 10 more
    /// than last time." when the weight went up.
    static func workSentence(last: ExerciseHistory.Work, previous: ExerciseHistory.Work) -> String {
        let load = poundsText(last.topLoadLb)
        if last.topLoadLb > previous.topLoadLb {
            return "Up to \(load) lb, \(poundsText(last.topLoadLb - previous.topLoadLb)) more than last time."
        }
        let more = last.totalReps - previous.totalReps
        if last.topLoadLb == previous.topLoadLb, more != 0 {
            return "\(load) lb for \(last.totalReps) reps, \(abs(more)) \(more > 0 ? "more" : "fewer") than last time."
        }
        return "\(load) lb for \(last.totalReps) reps."
    }
}
