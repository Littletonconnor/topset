@_exported import Foundation
@_exported import FoundationGaps

public let CHHapticTimeImmediate: TimeInterval = 0
public final class CHHapticEventParameter: NSObject {
    public enum ID: Sendable { case hapticIntensity, hapticSharpness }
    public init(parameterID: ID, value: Float) {}
}
public final class CHHapticEvent: NSObject {
    public enum EventType: Sendable { case hapticTransient, hapticContinuous, audioContinuous }
    public init(eventType: EventType, parameters: [CHHapticEventParameter], relativeTime: TimeInterval) {}
    public init(
        eventType: EventType, parameters: [CHHapticEventParameter], relativeTime: TimeInterval, duration: TimeInterval
    ) {}
}
public final class CHHapticDynamicParameter: NSObject {
    public enum ID: Sendable { case hapticIntensityControl, hapticSharpnessControl }
}
public final class CHHapticParameterCurve: NSObject {
    public final class ControlPoint: NSObject { public init(relativeTime: TimeInterval, value: Float) {} }
    public init(parameterID: CHHapticDynamicParameter.ID, controlPoints: [ControlPoint], relativeTime: TimeInterval) {}
}
public final class CHHapticPattern: NSObject {
    public var duration: TimeInterval { 1 }
    public init(events: [CHHapticEvent], parameters: [CHHapticDynamicParameter]) throws {}
    public init(events: [CHHapticEvent], parameterCurves: [CHHapticParameterCurve]) throws {}
}
public protocol CHHapticDeviceCapability { var supportsHaptics: Bool { get } }
public protocol CHHapticPatternPlayer { func start(atTime time: TimeInterval) throws }
struct NoHaptics: CHHapticDeviceCapability, CHHapticPatternPlayer {
    var supportsHaptics: Bool { false }
    func start(atTime time: TimeInterval) throws {}
}
public final class CHHapticEngine: NSObject {
    public var isAutoShutdownEnabled = false
    public init(audioSession: AnyObject? = nil) throws {}
    public class func capabilitiesForHardware() -> any CHHapticDeviceCapability { NoHaptics() }
    public func start() throws {}
    public func makePlayer(with pattern: CHHapticPattern) throws -> any CHHapticPatternPlayer { NoHaptics() }
}
