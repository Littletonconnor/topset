@_exported import SwiftUI

@MainActor @preconcurrency public protocol MapContent {
    associatedtype Body: MapContent
    @MapContentBuilder var body: Body { get }
}
extension Never: MapContent {}
public struct AnyMapContent: MapContent {
    nonisolated init() {}
    public var body: Never { return fatalError() }
}
extension ForEach: MapContent where Content: MapContent {
    public typealias Body = Never
    public var body: Never { return fatalError() }
    public init(
        _ data: Data, id: KeyPath<Data.Element, ID>, @MapContentBuilder content: @escaping (Data.Element) -> Content
    ) {
        self.init(standIn: ())
    }
    public init(_ data: Data, @MapContentBuilder content: @escaping (Data.Element) -> Content)
    where Data.Element: Identifiable, ID == Data.Element.ID { self.init(standIn: ()) }
}
@resultBuilder public struct MapContentBuilder {
    public static func buildExpression(_ content: some MapContent) -> AnyMapContent { AnyMapContent() }
    public static func buildBlock(_ content: AnyMapContent...) -> AnyMapContent { AnyMapContent() }
    public static func buildOptional(_ content: AnyMapContent?) -> AnyMapContent { AnyMapContent() }
    public static func buildEither(first: AnyMapContent) -> AnyMapContent { first }
    public static func buildEither(second: AnyMapContent) -> AnyMapContent { second }
    public static func buildLimitedAvailability(_ content: AnyMapContent) -> AnyMapContent { content }
}
public struct MapPolyline: MapContent {
    public init(coordinates: [CLLocationCoordinate2D]) {}
    public var body: Never { return fatalError() }
    public func stroke(_ style: some ShapeStyle, style line: StrokeStyle) -> some MapContent { AnyMapContent() }
    public func stroke(_ style: some ShapeStyle, lineWidth: CGFloat = 1) -> some MapContent { AnyMapContent() }
}
public struct Annotation<Content: View>: MapContent {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    public init(
        _ title: LocalizedStringKey, coordinate: CLLocationCoordinate2D, anchor: UnitPoint = .center,
        @ViewBuilder content: () -> Content
    ) { parts = [Text(title), content()] }
    public var body: Never { return fatalError() }
}
public struct UserAnnotation: MapContent {
    public init() {}
    public var body: Never { return fatalError() }
}
extension MapContent {
    public func annotationTitles(_ visibility: Visibility = .automatic) -> some MapContent { AnyMapContent() }
}
public struct MapInteractionModes: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let pan = Self(rawValue: 1), zoom = Self(rawValue: 2), rotate = Self(rawValue: 4),
        pitch = Self(rawValue: 8)
    public static let all = Self(rawValue: 15)
}
public struct MapCameraPosition: Equatable, Sendable {
    public static let automatic = Self()
    public static func region(_ region: MKCoordinateRegion) -> Self { Self() }
    public static func userLocation(followsHeading: Bool = false, fallback: MapCameraPosition) -> Self { Self() }
    public static func camera(_ camera: MapCamera) -> Self { Self() }
    public var followsUserLocation: Bool { false }
    public var positionedByUser: Bool { false }
}
public struct MapCamera: Sendable {
    public init(centerCoordinate: CLLocationCoordinate2D, distance: Double, heading: Double = 0, pitch: Double = 0) {}
}
public struct MapCameraBounds: Sendable {
    public init(minimumDistance: Double? = nil, maximumDistance: Double? = nil) {}
}
public struct PointOfInterestCategories: Sendable { public static let excludingAll = Self(), all = Self() }
public struct MapStyle: Sendable {
    public enum Elevation: Sendable { case automatic, flat, realistic }
    public static let standard = Self()
    public static func standard(
        elevation: Elevation = .automatic, pointsOfInterest: PointOfInterestCategories = .all,
        showsTraffic: Bool = false
    ) -> Self { Self() }
}
public struct Map<Content: MapContent>: PrimitiveView {
    public init(
        initialPosition: MapCameraPosition, bounds: MapCameraBounds? = nil,
        interactionModes: MapInteractionModes = .all, @MapContentBuilder content: () -> Content
    ) {}
    public init(
        position: Binding<MapCameraPosition>, bounds: MapCameraBounds? = nil,
        interactionModes: MapInteractionModes = .all, @MapContentBuilder content: () -> Content
    ) {}
}
extension View {
    nonisolated public func mapStyle(_ style: MapStyle) -> some View { modifier(EmptyModifier()) }
    nonisolated public func mapControlVisibility(_ visibility: Visibility) -> some View { modifier(EmptyModifier()) }
    nonisolated public func mapControls(@ViewBuilder _ content: () -> some View) -> some View {
        modifier(EmptyModifier())
    }
}
