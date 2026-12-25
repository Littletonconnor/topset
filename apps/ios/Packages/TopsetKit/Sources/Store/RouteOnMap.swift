import MapKit
import Training

/// A route in the types Apple's maps draw. A long ride holds thousands of
/// points, so a screen makes this once and keeps it, never in its `body`.
public struct RouteOnMap {
    public let lines: [[CLLocationCoordinate2D]]
    public let region: MKCoordinateRegion

    public init(_ route: RunRoute) {
        lines = route.lines.map { $0.map(\.coordinate) }
        region = route.mapFrame.region
    }
}

extension RunTrack.Point {
    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension RunMapFrame {
    public var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(latitudeDelta: north - south, longitudeDelta: east - west))
    }
}
