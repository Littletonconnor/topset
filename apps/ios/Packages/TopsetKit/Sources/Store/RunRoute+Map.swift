import MapKit
import Training

// A route in the types Apple's maps draw.
extension RunRoute {
    public var coordinates: [[CLLocationCoordinate2D]] { lines.map { $0.map(\.coordinate) } }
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
