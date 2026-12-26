import DesignSystem
import Store
import SwiftUI
import Training

/// A weight goal on the lifter's own scale: the hand at this week's average,
/// and the band from where they started.
struct WeightGoalDial: View {
    let read: WeightTrailRead

    var body: some View {
        WeightDial(now: shown(read.weeks.last?.averageLb ?? read.goal.startLb), from: shown(read.goal.startLb))
    }

    private func shown(_ pounds: Double) -> Double { WeightUnit.current.fromPounds(pounds) }
}
