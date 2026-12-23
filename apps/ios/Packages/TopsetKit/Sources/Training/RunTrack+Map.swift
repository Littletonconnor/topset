import Foundation

/// The part of the map to show, in degrees.
public struct RunMapFrame: Sendable, Equatable {
    public var south: Double
    public var north: Double
    public var west: Double
    public var east: Double

    /// Whether `other` sits inside, clear of the edges by `margin` of each side.
    func holds(_ other: RunMapFrame, margin: Double) -> Bool {
        let tall = (north - south) * margin
        let wide = (east - west) * margin
        return other.south >= south + tall && other.north <= north - tall
            && other.west >= west + wide && other.east <= east - wide
    }
}

// The route as the live map draws it, and how much of the map to show.
extension RunTrack {
    /// The least ground the map shows across, in metres: close enough that the first steps draw a line you can see.
    static let closestMap = 250.0
    /// Room around the route, as a share of its longer side.
    static let mapRoom = 0.2
    /// The map moves once the route comes this near its edge, as a share of the map.
    static let mapEdge = 0.08

    /// The lines to draw. A lone point is a bad fix the next ones replaced, unless it's where you are now.
    public var mapLines: [[Point]] {
        route.enumerated().filter { $0.element.count > 1 || $0.offset == route.count - 1 }.map(\.element)
    }

    /// The whole route with room to grow, or `current` while the route still
    /// fits it, so the map holds still between moves. Nil before the first fix.
    public func mapFrame(keeping current: RunMapFrame?) -> RunMapFrame? {
        let points = mapLines.joined()
        guard let first = points.first else { return nil }
        var bounds = RunMapFrame(
            south: first.latitude, north: first.latitude, west: first.longitude, east: first.longitude)
        for point in points {
            bounds.south = min(bounds.south, point.latitude)
            bounds.north = max(bounds.north, point.latitude)
            bounds.west = min(bounds.west, point.longitude)
            bounds.east = max(bounds.east, point.longitude)
        }
        if let current, current.holds(bounds, margin: Self.mapEdge) { return current }

        let latitude = (bounds.south + bounds.north) / 2
        let longitude = (bounds.west + bounds.east) / 2
        let metresNorth = 111_195.0
        let metresEast = metresNorth * max(cos(latitude * .pi / 180), 0.01)
        let tall = (bounds.north - bounds.south) * metresNorth
        let wide = (bounds.east - bounds.west) * metresEast
        let room = max(tall, wide) * Self.mapRoom * 2
        let halfTall = max(tall + room, Self.closestMap) / 2 / metresNorth
        let halfWide = max(wide + room, Self.closestMap) / 2 / metresEast
        return RunMapFrame(
            south: latitude - halfTall, north: latitude + halfTall, west: longitude - halfWide,
            east: longitude + halfWide)
    }
}
