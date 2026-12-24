import DesignSystem
import Store
import SwiftUI
import Training

/// Then and now: the first weight and the heaviest since, for the same reps,
/// each as it looked loaded. A gold band is a best set in the latest workout.
/// Only lifts with a bar, dumbbell, kettlebell or stack to draw have one.
struct ThenAndNowCard: View {
    let story: ThenAndNow
    let then: LiftLoad
    let now: LiftLoad

    static let height: CGFloat = 132

    @Environment(\.dynamicTypeSize) private var typeSize

    init?(_ story: ThenAndNow?, exercise: CatalogExercise?, gym: GymInput) {
        guard let story else { return nil }
        let then = LiftLoad(exercise, loadLb: story.thenLb, gym: gym)
        let now = LiftLoad(exercise, loadLb: story.nowLb, gym: gym)
        guard then != .lifter, now != .lifter else { return nil }
        self.story = story
        self.then = then
        self.now = now
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row(ThenAndNow.day(story.thenDate), story.thenLb, then, gold: false)
            Divider().overlay(Palette.separator).padding(.horizontal, Space.s4)
            row(ThenAndNow.day(story.nowDate), story.nowLb, now, gold: story.isNew)
            Text(verbatim: story.gain)
                .font(.topsetHeadline).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
        }
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func row(_ day: String, _ loadLb: Double, _ load: LiftLoad, gold: Bool) -> some View {
        let words = VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: day).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            Text(verbatim: "\(loadText(loadLb)) × \(story.reps)").numberStyle(.md).foregroundStyle(Palette.ink)
        }
        .padding(Space.s4)
        if typeSize.isAccessibilitySize {
            words
        } else {
            picture(load, gold: gold)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .frame(height: Self.height)
                .overlay(alignment: .topLeading) { words }
        }
    }

    @ViewBuilder
    private func picture(_ load: LiftLoad, gold: Bool) -> some View {
        switch load {
        case .bar(let plates):
            let metric = WeightUnit.current == .kilograms
            WeightBar(plates: plates.map { WeightPlate($0, metric: metric) }, gold: gold, leading: 116)
        case .dumbbell(let label): weight(GymWeight(.dumbbell, label: label))
        case .kettlebell(let label): weight(GymWeight(.kettlebell, label: label))
        case .stack(let label, let share): weight(GymWeight(.stack, label: label, share: share))
        case .lifter: EmptyView()
        }
    }

    private func weight(_ weight: GymWeight) -> some View {
        weight.frame(width: 190).padding(.trailing, Space.s2)
    }
}
