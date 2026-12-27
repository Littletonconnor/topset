import HealthKit
@_exported import SwiftUI

public enum WKHapticType: Int, Sendable { case notification, success, failure, start, stop, click, directionUp, retry }
@MainActor public final class WKInterfaceDevice: NSObject {
    public class func current() -> WKInterfaceDevice { WKInterfaceDevice() }
    public func play(_ type: WKHapticType) {}
}
@MainActor public protocol WKApplicationDelegate: NSObjectProtocol {
    func applicationDidFinishLaunching()
    func applicationDidBecomeActive()
    func handle(_ workoutConfiguration: HKWorkoutConfiguration)
    func handleActiveWorkoutRecovery()
}
