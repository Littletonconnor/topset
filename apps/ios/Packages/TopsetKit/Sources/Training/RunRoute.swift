import Foundation

/// Where a finished run, walk, hike or ride went: a line for each stretch
/// between pauses. It shows where the lifter lives, so it stays on the phone.
public struct RunRoute: Sendable, Equatable {
    /// Points nearer than this to the last one kept are left out: the line looks the same and the file stays small.
    static let spacing = 5.0
    /// Degrees are kept to the fifth decimal, about a metre.
    private static let scale = 100_000.0

    public let lines: [[RunTrack.Point]]
    /// The ground it covers.
    let bounds: RunMapFrame
    /// The part of the map to show: the whole route, with room around it.
    public var mapFrame: RunMapFrame { .around(bounds) }

    /// Nil when no line has two places on it.
    public init?(lines: [[RunTrack.Point]]) {
        self.init(kept: lines.map(Self.thinned))
    }

    private init?(kept: [[RunTrack.Point]]) {
        let drawn = kept.filter { $0.count > 1 }
        let places = drawn.joined().map { RunMapFrame($0) }
        guard let first = places.first else { return nil }
        lines = drawn
        bounds = places.dropFirst().reduce(first) { $0.union($1) }
    }

    /// The route of a tracked run; nil on a treadmill and before it went anywhere.
    public init?(_ track: RunTrack) {
        self.init(lines: track.route)
    }

    public var start: RunTrack.Point? { lines.first?.first }
    public var finish: RunTrack.Point? { lines.last?.last }

    private static func thinned(_ line: [RunTrack.Point]) -> [RunTrack.Point] {
        guard let first = line.first, let last = line.last else { return [] }
        var kept = [first]
        for point in line.dropFirst() where RunTrack.metres(from: kept[kept.count - 1], to: point) >= spacing {
            kept.append(point)
        }
        // It ends where the lifter did, however short the last step.
        if kept.last != last { kept.append(last) }
        return kept
    }
}

// The route as the text its file holds: a place a line, "4076640 -7397430" in
// hundred-thousandths of a degree, and an empty line for each pause.
extension RunRoute {
    public var text: String {
        lines.map { line in
            line.map { "\(Int(($0.latitude * Self.scale).rounded())) \(Int(($0.longitude * Self.scale).rounded()))" }
                .joined(separator: "\n")
        }
        .joined(separator: "\n\n")
    }

    /// Nil when `text` holds no route.
    public init?(text: String) {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).split(separator: "")
        self.init(kept: lines.map { $0.compactMap(Self.point) })
    }

    private static func point(_ line: Substring) -> RunTrack.Point? {
        let parts = line.split(separator: " ").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        let point = RunTrack.Point(latitude: Double(parts[0]) / scale, longitude: Double(parts[1]) / scale)
        return abs(point.latitude) <= 90 && abs(point.longitude) <= 180 ? point : nil
    }
}
