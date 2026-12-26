import SwiftUI

/// How far a lift is from its goal, on the bar: the plates for the weight the
/// lifter is at now, and beyond them, faint and dashed, the ones still to go
/// on. Once the goal is reached every plate has a gold band. It says nothing
/// to VoiceOver: the words beside it do.
public struct GoalBar: View {
    private let plates: [WeightPlate]
    private let settled: Int
    private let isReached: Bool
    private let leading: CGFloat

    /// - Parameters:
    ///   - now: the plates on each side for the weight now.
    ///   - toGo: the plates that make up the difference.
    ///   - leading: where the bar's near end starts.
    public init(now: [WeightPlate], toGo: [WeightPlate], isReached: Bool = false, leading: CGFloat = 0) {
        let on = WeightPlate.fitting(now)
        settled = on.count
        plates = on + Self.fitting(toGo, beyond: on)
        self.isReached = isReached
        self.leading = leading
    }

    public var body: some View {
        Canvas { context, size in
            BarPainter(
                layout: BarLayout(size: size, leading: leading, slots: 1),
                plates: plates.map { $0.onBar(gold: isReached) }, clipped: isReached
            )
            .paintGoal(settled, gap: Self.gap(plates), in: context)
        }
        .accessibilityHidden(true)
    }

    /// The plates still to go on that the sleeve has room for.
    static func fitting(_ toGo: [WeightPlate], beyond on: [WeightPlate]) -> [WeightPlate] {
        var room = BarLayout.room - length(on)
        return toGo.sorted { $0.weight > $1.weight }.prefix { plate in
            room -= length([plate])
            return room >= 0
        }
    }

    /// How far out the plates to go wait, in millimetres: less on a full sleeve.
    static func gap(_ plates: [WeightPlate]) -> CGFloat { min(95, max(0, BarLayout.room - length(plates))) }

    private static func length(_ plates: [WeightPlate]) -> CGFloat {
        plates.reduce(0) { $0 + WeightPlate.sizes[$1.size].thickness }
    }
}

#Preview {
    VStack {
        GoalBar(
            now: [45, 45, 45, 45, 25].map { WeightPlate($0, metric: false) },
            toGo: [10, 10].map { WeightPlate($0, metric: false) })
        GoalBar(now: [45, 45].map { WeightPlate($0, metric: false) }, toGo: [], isReached: true)
        GoalBar(now: [], toGo: [])
    }
    .frame(width: 190, height: 500)
    .background(Palette.surface1)
}
