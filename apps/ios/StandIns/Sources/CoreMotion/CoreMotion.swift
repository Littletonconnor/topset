@_exported import Foundation
@_exported import FoundationGaps

public typealias CMPedometerHandler = @Sendable (CMPedometerData?, (any Error)?) -> Void
public final class CMPedometerData: NSObject, @unchecked Sendable {
    public let numberOfSteps = NSNumber(value: 0)
    public let distance: NSNumber? = nil
    public let endDate = Date()
}
public enum CMAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
public final class CMPedometer: NSObject {
    public class func isStepCountingAvailable() -> Bool { false }
    public class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
    public func startUpdates(from start: Date, withHandler handler: @escaping CMPedometerHandler) {}
    public func stopUpdates() {}
    public func queryPedometerData(from start: Date, to end: Date, withHandler handler: @escaping CMPedometerHandler) {}
}
