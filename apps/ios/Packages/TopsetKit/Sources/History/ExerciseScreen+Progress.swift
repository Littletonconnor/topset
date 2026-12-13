import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The progress cards: the 1RM climb with its change, weight and reps.
extension ExerciseScreen {
    /// "Est. 1RM", the latest estimate large, and how far it moved in the
    /// window: "+28 lb since Sep 2".
    func climbHeader(_ steps: [ExerciseHistory.Step]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Est. 1RM").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
            if let last = steps.last {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: loadText(last.e1rmLb, whole: true))
                        .numberStyle(.hero).fontDesign(.rounded)
                        .foregroundStyle(Palette.ink)
                    Text(verbatim: WeightUnit.current.symbol)
                        .font(.topsetHeadline).foregroundStyle(Palette.ink3)
                }
                if let change = Self.changeText(steps) {
                    Text(verbatim: change).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "+28 lb since Sep 2", "−5 lb since Sep 2", or nil with one session or no change.
    static func changeText(_ steps: [ExerciseHistory.Step]) -> String? {
        guard steps.count > 1, let first = steps.first, let last = steps.last else { return nil }
        let change = (last.e1rmLb - first.e1rmLb).rounded()
        guard change != 0 else { return nil }
        let since = first.date.formatted(.dateTime.day().month(.abbreviated))
        let sign = change > 0 ? "+" : "−"
        return "\(sign)\(loadLabel(abs(change), whole: true)) since \(since)"
    }

    /// The climb toward the next milestone. Three sessions draw the chart,
    /// two are a then-and-now, one is a starting line with what beats it.
    func climb(_ history: ExerciseHistory, steps: [ExerciseHistory.Step], milestone: Milestone) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            climbHeader(steps)
            if steps.count >= 3 {
                ClimbChart(figures: figures, milestone: milestone)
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

    /// "Your chart starts next session. To beat Dec 11, try 250 × 6." One
    /// more rep on the set the estimate came from, at the same RPE, always
    /// raises the estimate.
    func nextTimeText(_ history: ExerciseHistory) -> String {
        Self.nextTimeText(history.latest)
    }

    static func nextTimeText(_ latest: ExerciseHistory.Session?) -> String {
        guard let latest, let set = latest.bestSet, let reps = set.reps else {
            return "Your chart starts next session."
        }
        var more = set
        more.reps = reps + 1
        let day = latest.date.formatted(.dateTime.day().month(.abbreviated))
        return "Your chart starts next session. To beat \(day), try \(PersonalBest.setText(more))."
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
        let load = loadLabel(last.topLoadLb)
        if last.topLoadLb > previous.topLoadLb {
            return "Up to \(load), \(loadText(last.topLoadLb - previous.topLoadLb)) more than last time."
        }
        let more = last.totalReps - previous.totalReps
        if last.topLoadLb == previous.topLoadLb, more != 0 {
            return "\(load) for \(last.totalReps) reps, \(abs(more)) \(more > 0 ? "more" : "fewer") than last time."
        }
        return "\(load) for \(last.totalReps) reps."
    }
}
