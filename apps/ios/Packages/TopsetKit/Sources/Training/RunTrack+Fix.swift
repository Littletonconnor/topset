import Foundation

// Where the phone was, and how far apart two places are.
extension RunTrack {
    /// One GPS reading.
    public struct Fix: Sendable, Equatable {
        public var at: Date
        public var latitude: Double
        public var longitude: Double
        /// Metres; negative when the phone has no position.
        public var accuracy: Double
        public var altitude: Double?

        public init(at: Date, latitude: Double, longitude: Double, accuracy: Double, altitude: Double? = nil) {
            self.at = at
            self.latitude = latitude
            self.longitude = longitude
            self.accuracy = accuracy
            self.altitude = altitude
        }
    }

    /// A place on the route.
    public struct Point: Sendable, Equatable {
        public var latitude: Double
        public var longitude: Double

        public init(latitude: Double, longitude: Double) {
            self.latitude = latitude
            self.longitude = longitude
        }
    }

    /// Great-circle distance between two fixes, in metres.
    static func metres(from first: Fix, to second: Fix) -> Double {
        metres(
            from: Point(latitude: first.latitude, longitude: first.longitude),
            to: Point(latitude: second.latitude, longitude: second.longitude))
    }

    static func metres(from first: Point, to second: Point) -> Double {
        let radius = 6_371_008.8
        let lat1 = first.latitude * .pi / 180
        let lat2 = second.latitude * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (second.longitude - first.longitude) * .pi / 180
        let haversine = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * radius * asin(min(1, sqrt(haversine)))
    }
}
