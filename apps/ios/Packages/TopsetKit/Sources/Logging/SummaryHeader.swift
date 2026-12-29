import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The top of Workout complete: what the workout showed, on a full-width sky, with the week and the workout that
/// comes next on its ground. A new best stands in the rack it was lifted in, its own plates bending the bar; any
/// other day shows its lifts side by side, a plate under each for every set.
struct SummaryHeader: View {
    let summary: WorkoutSummaryText.Summary
    let place: SkyPlace
    let light: TrailLight

    @State private var gym: GymInput?
    @Environment(\.modelContext) private var context

    var body: some View {
        SkyHeader(picture, place: place, light: light) {
            SkyWords(eyebrow: summary.eyebrow, title: summary.hero.title, detail: summary.hero.detail)
        } ground: {
            if let week = summary.week { ground(week) }
        }
        .onAppear { gym = gym ?? WorkoutLog(context: context).gym }
    }

    private func ground(_ week: WorkoutSummaryText.Week) -> some View {
        SideBySide(alignment: .firstTextBaseline) {
            Text(verbatim: week.short).fontWeight(.semibold)
        } trailing: {
            if let next = week.next { Text(verbatim: next) }
        }
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(verbatim: [week.short, week.line, week.next].compactMap(\.self).joined(separator: ". ")))
    }

    private var picture: HeaderPicture {
        guard let bar = summary.hero.bar else { return summary.lifts.isEmpty ? .land : .lifts(summary.lifts) }
        return plates(bar).map(HeaderPicture.bar) ?? .lifter(bar.exerciseID)
    }

    /// Each side's plates, for a lift on a straight bar.
    private func plates(_ bar: WorkoutSummaryText.Hero.Bar) -> [WeightPlate]? {
        guard let gym,
            case .bar(let plates) = LiftLoad.forSet(
                Catalog.exercise(bar.exerciseID), loadLb: bar.loadLb, gym: gym)
        else { return nil }
        return plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }
    }
}
