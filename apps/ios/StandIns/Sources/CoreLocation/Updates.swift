import Foundation

public final class CLServiceSession: Sendable {
    public enum AuthorizationRequirement: Sendable { case none, whenInUse, always }
    public init(authorization: AuthorizationRequirement) {}
    public func invalidate() {}
}
public final class CLBackgroundActivitySession: Sendable {
    public init() {}
    public func invalidate() {}
}
public struct CLLocationUpdate: Sendable {
    public enum LiveConfiguration: Sendable { case `default`, automotiveNavigation, otherNavigation, fitness, airborne }
    public var location: CLLocation? { nil }
    public var stationary: Bool { false }
    public var authorizationDenied: Bool { false }
    public var authorizationDeniedGlobally: Bool { false }
    public var authorizationRestricted: Bool { false }
    public var authorizationRequestInProgress: Bool { false }
    public var insufficientlyInUse: Bool { false }
    public var locationUnavailable: Bool { false }
    public var accuracyLimited: Bool { false }
    public var serviceSessionRequired: Bool { false }
    public static func liveUpdates(_ configuration: LiveConfiguration = .default) -> AsyncThrowingStream<
        CLLocationUpdate, any Error
    > {
        AsyncThrowingStream { $0.finish() }
    }
}
