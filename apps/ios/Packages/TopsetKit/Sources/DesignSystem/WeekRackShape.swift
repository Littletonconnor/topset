import CoreGraphics

/// Someone's bar on the rack: a plate for each week that counts.
public struct WeekRackBar: Identifiable, Equatable, Sendable {
    public let id: String
    /// Under their face.
    let name: String
    let color: PlateColor
    /// Oldest week first, this week last.
    let weeks: [Bool]
    let count: Int

    public init(id: String, name: String, color: PlateColor, weeks: [Bool]) {
        self.id = id
        self.name = name
        self.color = color
        self.weeks = weeks
        count = weeks.count { $0 }
    }

    /// Over the first bar, for the tops of the posts.
    public static let head: CGFloat = 20

    /// Where a week's plates are, from the leading edge, for the month names under them.
    public static func across(week: Int, of weeks: Int, width: CGFloat) -> CGFloat {
        WeekRackShape(width: width, bars: 1, weeks: weeks).plate(bar: 0, week: week).minX
    }
}

/// Where a rack's bars and plates go.
struct WeekRackShape: Equatable {
    let width: CGFloat
    let bars: Int
    let weeks: Int

    static let head = WeekRackBar.head

    /// The room a bar has, less when there are many.
    var row: CGFloat { bars <= 5 ? 84 : bars <= 7 ? 66 : 56 }
    var plate: CGFloat { bars <= 5 ? 46 : bars <= 7 ? 38 : 30 }
    var face: CGFloat { bars <= 5 ? 44 : bars <= 7 ? 38 : 30 }
    /// A name under a face; the two together are centred on their bar.
    var name: CGFloat { bars <= 5 ? 18 : 15 }
    /// Down to the ground the posts stand on.
    var height: CGFloat { Self.head + row * CGFloat(bars) }

    /// The bars, from the end by the faces to the end by the numbers.
    var steel: ClosedRange<CGFloat> { 70...max(width - 48, 71) }
    /// The middle of each post.
    var posts: [CGFloat] { [steel.lowerBound + 12, steel.upperBound - 10] }

    func middle(_ bar: Int) -> CGFloat { Self.head + row * (CGFloat(bar) + 0.5) }

    /// The width a week has.
    var slot: CGFloat { (steel.upperBound - steel.lowerBound - 18) / CGFloat(max(weeks, 1)) }

    func plate(bar: Int, week: Int) -> CGRect {
        CGRect(
            x: steel.lowerBound + 12 + slot * CGFloat(week), y: middle(bar) - plate / 2, width: max(slot - 3, 1),
            height: plate)
    }
}
