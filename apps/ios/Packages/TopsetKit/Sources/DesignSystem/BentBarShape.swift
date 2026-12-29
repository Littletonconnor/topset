import CoreGraphics
import Foundation

/// Where a bar in a rack, its plates and the bend they put in it go.
struct BentBarShape: Equatable {
    /// A plate on one end, from the collar out.
    struct Plate: Equatable {
        /// From the bar's middle.
        let out: CGFloat
        let width: CGFloat
        let height: CGFloat
    }

    let size: CGSize
    let plates: [Plate]
    /// How far the ends hang under the rack once every plate is on.
    let sag: CGFloat

    /// The ground under the rack.
    static let foot: CGFloat = 21
    /// The rack's half width, and where the collars are.
    static let hooks: CGFloat = 40
    static let collar: CGFloat = 108
    /// Half the bar.
    static let half: CGFloat = 172
    /// The room on each end, less the clip.
    static let sleeve: CGFloat = 54
    /// A plate's height for each millimetre it is across.
    private static let tall: CGFloat = 0.178
    private static let thick: CGFloat = 0.33
    private static let gap: CGFloat = 0.6

    /// - Parameter plates: one side's, as real millimetres, heaviest first.
    init(size: CGSize, plates: [(radius: CGFloat, thickness: CGFloat)]) {
        self.size = size
        let long = plates.reduce(0) { $0 + $1.thickness * Self.thick + Self.gap }
        let squeeze = min(1, Self.sleeve / max(long, 1))
        var out = Self.collar + 3.5
        self.plates = plates.map { plate in
            let width = plate.thickness * Self.thick * squeeze
            defer { out += width + Self.gap }
            return Plate(out: out + width / 2, width: width, height: plate.radius * 2 * Self.tall)
        }
        // Two large plates a side bend it as far as a real bar bends for a heavy squat; more, a little further.
        let heavy = plates.reduce(0) { $0 + $1.radius * $1.radius * $1.thickness } / (225 * 225 * 38)
        sag = 16 * CGFloat(1 - exp(-Double(heavy) * 0.7))
    }

    /// Smaller where the picture is narrower than the bar.
    var scale: CGFloat { min(1, size.width / 366) }
    var ground: CGFloat { size.height - Self.foot }
    /// The bar at the rack.
    var bar: CGFloat { size.height - 63 }
    /// Where the clip goes.
    var clip: CGFloat { (plates.last.map { $0.out + $0.width / 2 } ?? Self.collar + 3) + 3.4 }

    /// How far under the rack the bar is at a place out from its middle: a touch over it between the hooks.
    func dip(at out: CGFloat, bend: CGFloat) -> CGFloat {
        sag * bend * (out * out - Self.hooks * Self.hooks) / (150 * 150)
    }

    /// How far the bar has turned at a place, in radians.
    func turn(at out: CGFloat, bend: CGFloat) -> Double { atan(Double(2 * sag * bend * out / (150 * 150))) }
}
