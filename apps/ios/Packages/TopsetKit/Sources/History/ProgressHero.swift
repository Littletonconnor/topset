import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The top of the Exercise screen: the latest estimated 1RM, one sentence on
/// how it moved, the weight drawn as a loaded bar (barbell lifts only), and
/// how far it is to the next milestone.
struct ProgressHero: View {
    let history: ExerciseHistory
    let figures: ExerciseHistory.Figures
    /// Shared with the climb chart, picked from the best estimate ever.
    let milestone: Milestone
    let loading: LoadingType

    private var steps: [ExerciseHistory.Step] { figures.steps }

    var body: some View {
        if let latest = history.latest, let e1rm = latest.e1rmLb {
            VStack(alignment: .leading, spacing: Space.s2) {
                number(latest, e1rm: e1rm)
                Text(verbatim: Self.sentence(steps: steps, latest: latest))
                    .font(.topsetCallout).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if loading == .barbell {
                    let load = PlateLoad(e1rm)
                    LoadedBar(load: load).padding(.top, Space.s2)
                    Text(verbatim: "\(load.text), on a 45 lb bar")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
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
                Text(verbatim: poundsText(e1rm.rounded())).numberStyle(.hero).fontDesign(.rounded)
                    .foregroundStyle(Palette.ink)
                Text("lb").font(.system(.title3, design: .rounded, weight: .semibold)).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "Next: three plates 315", a bar from the last milestone, "23 lb to go",
    /// all measured from the best estimate ever.
    private func nextMilestone(best e1rm: Double) -> some View {
        let next = milestone
        let from = Milestone.last(atOrBelow: e1rm, loading: loading)
        let share = min(max((e1rm - from.loadLb) / max(next.loadLb - from.loadLb, 1), 0), 1)
        return VStack(alignment: .leading, spacing: Space.s2) {
            HStack {
                Text(verbatim: next.name.map { "Next: \($0.lowercased())" } ?? "Next milestone")
                    .font(.topsetHeadline)
                Spacer(minLength: Space.s2)
                Text(verbatim: poundsText(next.loadLb))
                    .font(.system(.headline, design: .rounded, weight: .bold)).monospacedDigit()
            }
            .foregroundStyle(Palette.ink)
            Capsule().fill(Palette.fillControl).frame(height: 10)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Palette.accentText).frame(width: proxy.size.width * share)
                    }
                }
            Text(verbatim: "\(poundsText((next.loadLb - e1rm).rounded(.up))) lb to go")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    /// "Up 65 lb since Jul 18, with 12 new bests." The words follow the window
    /// the chart shows; one session is a starting line, not a change.
    static func sentence(steps: [ExerciseHistory.Step], latest: ExerciseHistory.Session) -> String {
        guard let first = steps.first, let last = steps.last, steps.count > 1 else {
            return latest.bestSetText.map { "From \($0). This is your starting line." } ?? "Your starting line."
        }
        let change = (last.e1rmLb - first.e1rmLb).rounded()
        let since = first.date.formatted(.dateTime.day().month(.abbreviated))
        let prs = steps.dropFirst().filter(\.isPR).count
        let bests = prs > 0 ? ", with \(prs) new best\(prs == 1 ? "" : "s")" : ""
        if change > 0 { return "Up \(poundsText(change)) lb since \(since)\(bests)." }
        if change < 0 {
            return "\(poundsText(-change)) lb under \(since)\(bests). Your best is \(poundsText(last.bestLb))."
        }
        return "Level since \(since)\(bests)."
    }
}
