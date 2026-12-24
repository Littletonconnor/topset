import CoreGraphics

/// Where the rack stands in the picture: a bar for each level, the lowest at
/// the bottom, on the right so that the levels' names have clear sky beside them.
struct RackLayout: Equatable {
    let size: CGSize
    let step: CGFloat
    /// The rack's middle, across.
    let middle: CGFloat
    /// From the middle to an upright.
    let half: CGFloat
    /// Makes room for a very heavy bar by drawing its plates thinner.
    let squeeze: CGFloat
    /// From an upright to the first plate, and past the last plate.
    let collar: CGFloat
    let sleeve: CGFloat
    /// Where the rack's feet are.
    let ground: CGFloat
    /// Half the plate in the sky.
    private let glow: CGFloat
    /// How far above the ground the lowest bar is, in steps.
    private let lift: CGFloat
    private let count: Int

    /// The land in front of the rack.
    static let foreground: CGFloat = 18
    /// Between two plates.
    static let gap: CGFloat = 1
    /// How far above the top bar the uprights go, and how far below the lowest their feet are, in steps.
    private static let above: CGFloat = 0.66
    private static let below: CGFloat = 0.72

    /// - Parameters:
    ///   - top: the height at the top that words need.
    init(size: CGSize, top: CGFloat, bars: [RackBar]) {
        self.size = size
        count = max(bars.count, 1)
        collar = 12
        sleeve = 10
        lift = Self.below
        ground = size.height - Self.foreground
        let steps = CGFloat(count - 1) + Self.above + Self.below
        step = min(max((size.height - Self.foreground - top) / (steps + 0.3), 24), 84)
        glow = min(size.width * 0.32, step * 1.9)
        middle = size.width * 0.635
        let room = size.width - middle - collar - sleeve - 2
        if bars.contains(where: \.isDumbbells) {
            half = min(90, room)
            squeeze = 1
        } else {
            let heaviest = bars.map { $0.edges.reduce(0) { $0 + $1.width + Self.gap } }.max() ?? 0
            half = min(70, max(52, room - heaviest))
            squeeze = min(1, (room - half) / max(heaviest, 1))
        }
    }

    /// One bar across a card, on its trailing side. The uprights run past the top.
    init(strip size: CGSize, bar: RackBar) {
        self.size = size
        count = 1
        collar = 6
        sleeve = 6
        step = size.height * 0.78
        glow = size.height * 0.7
        ground = size.height - 10
        middle = size.width - Self.stripReach - 8
        lift = (ground - size.height * 0.48) / step
        half = bar.isDumbbells ? 50 : 22
        let heaviest = bar.edges.reduce(0) { $0 + $1.width + Self.gap }
        squeeze = min(0.75, (Self.stripReach - half - collar - sleeve) / max(heaviest, 1))
    }

    /// From the middle to the end of a strip's bar.
    private static let stripReach: CGFloat = 68
    /// How much of a strip's width the bar takes, which its words leave clear.
    static let stripWidth = stripReach * 2 + 16

    /// The top of the uprights.
    var crown: CGFloat { height(of: Double(count - 1)) - step * Self.above }

    /// How far down a level's bar is; part of the way between two while the sun climbs.
    func height(of level: Double) -> CGFloat { ground - step * lift - step * CGFloat(level) }

    /// The plate in the sky, behind a level's bar.
    func sun(at level: Double) -> CGRect {
        CGRect(x: middle - glow, y: height(of: level) - glow, width: glow * 2, height: glow * 2)
    }

    /// How large a dumbbell's head is, `size` of the way from the lightest drawn to the heaviest.
    func head(_ size: Double) -> CGSize {
        let share = 0.5 + 0.5 * CGFloat(size)
        return CGSize(width: 17 * share, height: step * 0.69 * share)
    }

    /// What a pin stands on: the bar itself, or the shelf under a pair of dumbbells.
    func rest(of level: Int, load: RackBar.Load) -> CGFloat {
        let height = height(of: Double(level))
        if case .dumbbells(let size) = load { return height + head(size).height / 2 }
        return height - 2
    }

    /// A name and its weight take a line each, or share one where the bars are close together.
    var stacksNames: Bool { step >= 44 }

    /// How wide the names may be before they reach the plates.
    var nameWidth: CGFloat { max(90, middle - half - collar - 40) }
}
