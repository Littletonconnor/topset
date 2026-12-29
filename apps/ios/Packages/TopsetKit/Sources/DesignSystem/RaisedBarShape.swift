import CoreGraphics
import Foundation

/// Where everyone's bar is on the one rack they share: up a hole for every
/// half percent gained, from the hole they all started on.
struct RaisedBarShape: Equatable {
    let room: PictureRoom
    let count: Int
    /// The rack's middle, across, and from there to an upright and to a bar's end.
    let middle: CGFloat
    let half: CGFloat
    let reach: CGFloat
    /// The top of the uprights, their feet, and the hole everyone starts on.
    let crown: CGFloat
    let floor: CGFloat
    let start: CGFloat
    /// One percent.
    let step: CGFloat
    /// The most the rack has holes for, in percent.
    let most: Int
    let unit: CGFloat
    let faceSize: CGFloat
    let sun: CGRect
    /// From a card's words to the plate behind the rack.
    static let gap: CGFloat = 8

    /// - Parameters:
    ///   - highest: the biggest gain on it, in percent.
    init(highest: Double, count: Int, room: PictureRoom) {
        self.room = room
        self.count = count
        // Always a hole or two to go.
        most = max(4, Int((highest + 0.6).rounded(.up)))
        let size = room.size
        middle = size.width * (room.isCard ? 0.5 : 0.47)
        floor = room.isCard ? room.down(0.9) : room.foot - min(56, room.height * 0.12)
        unit = room.isCard ? room.height / 150 * 0.52 : min(1, room.height / 420)
        crown = room.top + (room.isCard ? room.height * 0.14 : 8)
        start = floor - (room.isCard ? 15 : 55 * unit)
        half = 82 * unit
        reach = 150 * unit
        faceSize = count > 2 ? 40 * unit + (room.isCard ? 5 : 0) : (room.isCard ? 25 : 46 * unit)
        // The holes end under the beam, and a pin on the highest bar ends under the words or a card's edge.
        let pin = PinOutline.height(face: faceSize) + 2.5 * unit + 2
        step = max(1, min((start - crown - 29 * unit) / CGFloat(most), (start - room.top - pin) / max(highest, 1)))
        // Under a card's words its top stays a gap below them; with none it may run past the card's edge.
        let full = room.isCard ? room.height * 0.4 : min(150, room.height * 0.34)
        let radius = room.isCard && room.top > 0 ? min(full, (floor - room.top - Self.gap) / 2.4) : full
        sun = CGRect(center: CGPoint(x: middle, y: floor - radius * 1.4), radius: radius)
    }

    /// How far down a gain is. A slip stays on the hole it started from.
    func height(_ gain: Double) -> CGFloat { start - step * CGFloat(max(0, gain)) }

    /// How far a bar's ends hang back, in points, while it still has some way to go.
    func whip(from gain: Double, to end: Double) -> CGFloat {
        min(max(height(gain) - height(end), 0) * 0.16, 7 * unit)
    }

    /// Across, for the pin of whoever is in this place, the lowest on the left.
    func pin(_ index: Int) -> CGFloat {
        guard count > 1 else { return middle }
        let apart = min(faceSize + 22 * unit, reach * 1.1 / CGFloat(count - 1))
        return middle + (CGFloat(index) - CGFloat(count - 1) / 2) * apart
    }

    /// The holes in an upright, each half a percent, the whole ones first said as true.
    var holes: [(height: CGFloat, isWhole: Bool)] {
        (0...(most * 2)).map { (start - CGFloat($0) * step / 2, $0.isMultiple(of: 2)) }
    }

    /// The percents written beside a rack that fills the screen: as many as fit without touching.
    var labels: [Int] {
        guard !room.isCard else { return [] }
        let every = max(1, Int((26 / step).rounded(.up)))
        return Array(stride(from: 0, through: most, by: every))
    }

    /// "Start", "+2%", or "4" where the numbers count holes, two to a percent.
    static func label(_ percent: Int, countsHoles: Bool) -> String {
        if percent == 0 { return String(localized: "Start") }
        return countsHoles ? "\(percent * 2)" : "+\(percent)%"
    }
}
