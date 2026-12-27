import Foundation
import Glibc

/// Moves the clock ahead by the days in `TOPSET_DAYS_AHEAD`, so the tests can run as if on another day.
/// A test that passes midweek and fails on a Sunday broke main more than once. Linux's Foundation asks
/// for the time by this name, and the one in the program comes before the system's.
private let secondsAhead = (getenv("TOPSET_DAYS_AHEAD").flatMap { Int(String(cString: $0)) } ?? 0) * 86_400

private typealias ReadClock = @convention(c) (clockid_t, UnsafeMutablePointer<timespec>?) -> Int32
private let systemClock = unsafeBitCast(
    dlsym(UnsafeMutableRawPointer(bitPattern: -1), "clock_gettime"), to: ReadClock.self)

@_cdecl("clock_gettime")
public func readClock(_ clock: clockid_t, _ time: UnsafeMutablePointer<timespec>?) -> Int32 {
    let result = systemClock(clock, time)
    if clock == CLOCK_REALTIME { time?.pointee.tv_sec += secondsAhead }
    return result
}
