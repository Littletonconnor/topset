import CoreGraphics
import Foundation

/// Where everyone's face goes on the trail so that nobody is hidden. People
/// who are level, or so close that one face would cover another, stand side by
/// side in one pin; everyone else has their own.
struct TrailCrowd: Equatable {
    /// Where a pointer touches the path, and how big a face is there.
    struct Place: Equatable {
        let tip: CGPoint
        let face: CGFloat
    }

    struct Spot: Equatable {
        /// The middle of the face.
        let center: CGPoint
        let face: CGFloat
        /// Which pin it is in, the furthest being 0.
        let order: Int
    }

    /// The people who stand together, and the outline round them.
    struct Pin: Equatable, Identifiable {
        /// The nearest of them.
        let id: String
        let outline: PinOutline
        /// Nearer pins are drawn over further ones.
        let order: Int
    }

    /// Kept clear at each edge of the picture.
    static let margin: CGFloat = 6

    let spots: [String: Spot]
    let pins: [Pin]

    /// - Parameters:
    ///   - width: the picture's.
    ///   - place: where a distance is on the path.
    init(_ walkers: [TrailWalker], width: CGFloat, place: (Double) -> Place) {
        // Nearest first, so the furthest of a group stands on its right.
        let sorted = walkers.sorted { ($0.metres, $0.id) < ($1.metres, $1.id) }
        var groups = sorted.map { Group([$0], width: width, place: place) }
        while let index = groups.indices.dropLast().first(where: { groups[$0].hides(groups[$0 + 1]) }) {
            groups[index] = Group(
                groups[index].walkers + groups[index + 1].walkers, width: width, place: place)
            groups.remove(at: index + 1)
        }
        for index in groups.indices { groups[index].order = groups.count - 1 - index }
        spots = groups.reduce(into: [:]) { spots, group in
            for (index, walker) in group.walkers.enumerated() {
                spots[walker.id] = Spot(center: group.center(index), face: group.place.face, order: group.order)
            }
        }
        pins = groups.map { Pin(id: $0.walkers.first?.id ?? "", outline: $0.outline, order: $0.order) }
    }

    /// Some people in one pin.
    private struct Group {
        let walkers: [TrailWalker]
        let place: Place
        /// The first face's middle, and from each face to the next.
        let first: CGFloat
        let step: CGFloat
        var order = 0

        init(_ walkers: [TrailWalker], width: CGFloat, place: (Double) -> Place) {
            self.walkers = walkers
            let middle = walkers.map(\.metres).reduce(0, +) / Double(max(walkers.count, 1))
            self.place = place(middle)
            let pin = self.place.face + PinOutline.ring * 2
            let gaps = CGFloat(walkers.count - 1)
            // Shoulder to shoulder, closing up only when the picture is too narrow for that.
            step = gaps > 0 ? min(pin - PinOutline.ring, max(0, width - TrailCrowd.margin * 2 - pin) / gaps) : 0
            let half = (pin + gaps * step) / 2
            let low = half + TrailCrowd.margin
            let center = max(low, min(self.place.tip.x, width - low))
            first = center - gaps * step / 2
        }

        private var pin: CGFloat { place.face + PinOutline.ring * 2 }
        private var last: CGFloat { first + CGFloat(walkers.count - 1) * step }

        /// Whether more than a third of a face would be behind the other group's.
        func hides(_ next: Group) -> Bool {
            let face = min(pin, next.pin)
            let apart = next.first >= first ? next.first - last : first - next.last
            return apart < face * 0.64 && abs(next.place.tip.y - place.tip.y) < face * 0.64
        }

        func center(_ index: Int) -> CGPoint { CGPoint(x: first + CGFloat(index) * step, y: outline.middle) }

        var outline: PinOutline {
            // The point stays under the faces when the picture's edge moves them along.
            PinOutline(
                tip: CGPoint(x: max(first, min(place.tip.x, last)), y: place.tip.y), first: first, last: last,
                radius: pin / 2)
        }
    }
}
