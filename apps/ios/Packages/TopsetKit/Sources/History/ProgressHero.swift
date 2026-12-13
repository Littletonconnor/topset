import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The top of the Exercise screen: the latest estimated 1RM, one sentence on
/// how it moved, the nearest load under it drawn as a loaded bar with its sum
/// spelled out (barbell lifts on the gym's own bar), and how far it is to the
/// next milestone.
struct ProgressHero: View {
    let history: ExerciseHistory
    let figures: ExerciseHistory.Figures
    /// Shared with the climb chart, picked from the best estimate ever.
    let milestone: Milestone
    let loading: LoadingType
    /// The gym whose bar and plates draw the estimate, or nil to draw no bar:
    /// not a barbell lift, or the lifter logged loads under this bar's weight.
    let gym: GymInput?

    private var steps: [ExerciseHistory.Step] { figures.steps }

    var body: some View {
        if let latest = history.latest, let e1rm = latest.e1rmLb {
            VStack(alignment: .leading, spacing: Space.s2) {
                number(latest, e1rm: e1rm)
                Text(verbatim: Self.sentence(steps: steps, latest: latest, sessions: history.sessions.count))
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if let gym, PlateLoad.fits(e1rm, gym: gym) {
                    let load = PlateLoad(e1rm, gym: gym)
                    LoadedBar(load: load).padding(.top, Space.s2)
                    Text(verbatim: Self.barCaption(load, e1rm: e1rm))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                Divider().overlay(Palette.separator).padding(.vertical, Space.s1)
                nextMilestone(best: figures.bestLb ?? e1rm)
            }
            .padding(Space.s5)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }

    private func number(_ latest: ExerciseHistory.Session, e1rm: Double) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack {
                SectionLabel(verbatim: "Est. 1RM · \(latest.date.formatted(.dateTime.day().month(.abbreviated)))")
                Spacer(minLength: 0)
                if steps.last?.id == latest.id, steps.last?.isPR == true {
                    Badge(verbatim: "PR", prominent: true)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: loadText(e1rm, whole: true)).numberStyle(.hero).fontDesign(.rounded)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: WeightUnit.current.symbol).font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "Next milestone 95 lb", a bar from the last milestone, "42 lb to go ·
    /// a 25 a side", all measured from the best estimate ever.
    private func nextMilestone(best e1rm: Double) -> some View {
        let next = milestone
        let from = Milestone.last(atOrBelow: e1rm, loading: loading)
        let share = min(max((e1rm - from.loadLb) / max(next.loadLb - from.loadLb, 1), 0), 1)
        return VStack(alignment: .leading, spacing: Space.s2) {
            HStack {
                Text("Next milestone").font(.topsetHeadline)
                Spacer(minLength: Space.s2)
                Text(verbatim: next.title)
                    .font(.system(.headline, design: .rounded, weight: .bold)).monospacedDigit()
            }
            .foregroundStyle(Palette.ink)
            Capsule().fill(Palette.fillControl).frame(height: 10)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Palette.accentText).frame(width: proxy.size.width * share)
                    }
                }
            Text(verbatim: Self.toGoText(next, best: e1rm))
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    /// "42 lb to go · a 25 a side".
    static func toGoText(_ next: Milestone, best e1rm: Double) -> String {
        let toGo = "\(loadLabel((next.loadLb - e1rm.rounded()).rounded(.up))) to go"
        return next.plates.map { "\(toGo) · \($0)" } ?? toGo
    }

    /// "45 lb bar + 2.5 a side = 50 lb", and when the estimate can't be built
    /// exactly, which way it was rounded: "…, the nearest load under 53".
    static func barCaption(_ load: PlateLoad, e1rm: Double) -> String {
        let shown = e1rm.rounded()
        guard load.loadLb < shown else { return load.text }
        return "\(load.text), the nearest load under \(loadText(shown))"
    }

    /// "Up 65 lb since Jul 18, with 12 new bests." The words follow the window
    /// the chart shows. One session has no change yet, so it names its set and
    /// says when a set without RPE was counted to failure, as the AI is told.
    static func sentence(steps: [ExerciseHistory.Step], latest: ExerciseHistory.Session, sessions: Int) -> String {
        guard let first = steps.first, let last = steps.last, steps.count > 1 else {
            let which = sessions == 1 ? "your first session" : "the only session in this window"
            guard let set = latest.bestSet else { return "From \(which)." }
            let from = "From \(PersonalBest.setText(set)), \(which)."
            return set.rpe == nil ? from + " With no RPE logged, it counts as a set to failure." : from
        }
        let change = (last.e1rmLb - first.e1rmLb).rounded()
        let since = first.date.formatted(.dateTime.day().month(.abbreviated))
        let prs = steps.dropFirst().filter(\.isPR).count
        let bests = prs > 0 ? ", with \(prs) new best\(prs == 1 ? "" : "s")" : ""
        if change > 0 { return "Up \(loadLabel(change)) since \(since)\(bests)." }
        if change < 0 {
            return "\(loadLabel(-change)) under \(since)\(bests). Your best is \(loadText(last.bestLb))."
        }
        return "Level since \(since)\(bests)."
    }
}
