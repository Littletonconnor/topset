// The C and Objective-C the app's launch and frame measurements read.
import Foundation

public struct Selector: Sendable { public init(_ name: String) {} }
extension NotificationCenter {
    public func addObserver(_ observer: Any, selector: Selector, name: Notification.Name?, object: Any?) {}
}
public final class CADisplayLink: NSObject {
    public var timestamp: CFTimeInterval { 0 }
    public var targetTimestamp: CFTimeInterval { 0 }
    public init(target: Any, selector: Selector) {}
    public func add(to loop: RunLoop, forMode mode: RunLoop.Mode) {}
    public func invalidate() {}
}
public struct CFRunLoopActivity: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let beforeWaiting = Self(rawValue: 32), afterWaiting = Self(rawValue: 64)
}
public final class CFRunLoopObserver {}
public final class CFRunLoop {}
public struct CFRunLoopMode: Sendable { public static let commonModes: CFRunLoopMode? = CFRunLoopMode() }
public typealias CFIndex = Int
public func CFRunLoopGetMain() -> CFRunLoop { CFRunLoop() }
public func CFRunLoopAddObserver(_ loop: CFRunLoop, _ observer: CFRunLoopObserver?, _ mode: CFRunLoopMode?) {}
public func CFRunLoopObserverCreateWithHandler(
    _ allocator: AnyObject?, _ activities: UInt, _ repeats: Bool, _ order: CFIndex,
    _ block: @escaping (CFRunLoopObserver?, CFRunLoopActivity) -> Void
) -> CFRunLoopObserver? { nil }

public struct kinfo_proc {
    public struct extern_proc { public var p_starttime = timeval() }
    public var kp_proc = extern_proc()
    public init() {}
}
public let CTL_KERN: Int32 = 1
public let KERN_PROC: Int32 = 14
public let KERN_PROC_PID: Int32 = 1
public func sysctl(
    _ name: UnsafeMutablePointer<Int32>, _ count: UInt32, _ old: UnsafeMutableRawPointer?,
    _ size: UnsafeMutablePointer<Int>?,
    _ new: UnsafeMutableRawPointer?, _ newSize: Int
) -> Int32 { -1 }
extension ProcessInfo {
    public var isLowPowerModeEnabled: Bool { false }
    public enum ThermalState: Int, Sendable { case nominal, fair, serious, critical }
    public var thermalState: ThermalState { .nominal }
}
