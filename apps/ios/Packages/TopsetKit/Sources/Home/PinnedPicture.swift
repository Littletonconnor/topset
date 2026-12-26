import Contracts
import DesignSystem
import SwiftUI

/// What a pinned card looks like, small, beside its name in Edit Pinned. The
/// numbers in it are made up: it shows which card it is, never the lifter's own.
struct PinnedPicture: View {
    let type: WidgetType

    static let side: CGFloat = 56
    private static let bars: [[Double]] = [[45, 45, 25], [45, 25], [45, 45, 45]]

    var body: some View {
        picture
            .frame(width: Self.side, height: Self.side)
            .background(Palette.bg)
            .clipShape(.rect(cornerRadius: Radius.sm))
            .accessibilityHidden(true)
    }

    @ViewBuilder private var picture: some View {
        switch type {
        case .records: LiftScene("back-squat", light: .day)
        case .volume:
            VStack(spacing: Space.s1) {
                ForEach([6, 5, 3, 4], id: \.self) { SetSleeve(done: $0, target: 7, most: 7) }
            }
            .padding(Space.s2)
        case .program:
            BlockStacks(done: [3, 3, 1, 0], planned: 3, easy: [], current: 3, light: .day, share: 0.6, isSmall: true)
        case .consistency:
            MonthPlates(leading: 1, trained: (1...30).map { [2, 4, 6, 9, 11, 13, 16, 18].contains($0) }, today: 19)
                .padding(Space.s1)
        case .recovery: NightWeek([405, 440, 372, 460], usual: 420, isSmall: true)
        case .bodyweight: WeightDial(now: 182.4, from: 184.1, isSmall: true)
        case .goal: GoalBar(now: [45, 45, 25].map { WeightPlate($0, metric: false) }, toGo: [])
        case .wilks:
            VStack(spacing: 2) {
                ForEach(Self.bars, id: \.self) { plates in
                    FrontBar(plates: plates.map { WeightPlate($0, metric: false) })
                }
            }
            .padding(Space.s1)
        case .strength, .week, .calendar: RowIcon(type.systemImage)
        }
    }
}
