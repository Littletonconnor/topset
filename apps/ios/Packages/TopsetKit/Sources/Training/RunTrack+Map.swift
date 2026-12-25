import Foundation

/// The part of the map to show, in degrees.
public struct RunMapFrame: Sendable, Equatable {
    public var south: Double
    public var north: Double
    public var west: Double
    public var east: Double

    /// The smallest frame around both.
    func union(_ other: RunMapFrame) -> RunMapFrame {
        RunMapFrame(
            south: min(south, other.south), north: max(north, other.north), west: min(west, other.west),
            east: max(east, other.east))
    }

    /// Whether `other` sits inside, clear of the edges by `margin` of each side.
    func holds(_ other: RunMapFrame, margin: Double) -> Bool {
        let tall = (north - south) * margin
        let wide = (east - west) * margin
        return other.south >= south + tall && other.north <= north - tall
            && other.west >= west + wide && other.east <= east - wide
    }
}

extension RunMapFrame {
    init(_ point: RunTrack.Point) {
        self.init(south: point.latitude, north: point.latitude, west: point.longitude, east: point.longitude)
    }
}

// How much of the map to show around a route.
extension RunMapFrame {
    private static let metresNorth = 111_195.0
    /// The least ground the map shows across, in metres: close enough that the first steps draw a line you can see.
    private static let closest = 250.0
    /// Room around the route, as a share of its longer side.
    private static let room = 0.2

    /// Metres in a degree east, which shrinks towards the poles.
    private var metresEast: Double { Self.metresNorth * max(cos((south + north) / 2 * .pi / 180), 0.01) }

    /// The longer side, in metres.
    var across: Double { max((north - south) * Self.metresNorth, (east - west) * metresEast) }

    /// `bounds` in the middle, with room on every side.
    static func around(_ bounds: RunMapFrame) -> RunMapFrame {
        let latitude = (bounds.south + bounds.north) / 2
        let longitude = (bounds.west + bounds.east) / 2
        let tall = (bounds.north - bounds.south) * metresNorth
        let wide = (bounds.east - bounds.west) * bounds.metresEast
        let room = bounds.across * room * 2
        let halfTall = max(tall + room, closest) / 2 / metresNorth
        let halfWide = max(wide + room, closest) / 2 / bounds.metresEast
        return RunMapFrame(
            south: latitude - halfTall, north: latitude + halfTall, west: longitude - halfWide,
            east: longitude + halfWide)
    }
}

/// The ground a route's drawn lines cover, added to point by point.
struct RouteGround: Sendable, Equatable {
    /// Lines already ended.
    private var ended: RunMapFrame?
    /// The line being walked now.
    private var line: RunMapFrame?

    var bounds: RunMapFrame? {
        guard let line else { return ended }
        return ended?.union(line) ?? line
    }

    /// Starts a new line. `dropping` leaves out the one before it: a lone point the map doesn't draw.
    mutating func startLine(at point: RunTrack.Point, dropping: Bool) {
        if !dropping { ended = bounds }
        line = RunMapFrame(point)
    }

    mutating func grow(to point: RunTrack.Point) {
        let spot = RunMapFrame(point)
        line = line?.union(spot) ?? spot
    }
}

// The route as the live map draws it, and how much of the map to show.
extension RunTrack {
    /// The map moves once the route comes this near its edge, as a share of the map.
    static let mapEdge = 0.08

    /// The lines to draw. A lone point is a bad fix the next ones replaced, unless it's where you are now.
    public var mapLines: [[Point]] {
        route.enumerated().filter { $0.element.count > 1 || $0.offset == route.count - 1 }.map(\.element)
    }

    /// The whole route with room to grow, or `current` while the route still
    /// fits it, so the map holds still between moves. Nil before the first fix.
    public func mapFrame(keeping current: RunMapFrame?) -> RunMapFrame? {
        guard let bounds = ground.bounds else { return nil }
        if let current, current.holds(bounds, margin: Self.mapEdge) { return current }
        return .around(bounds)
    }
}
