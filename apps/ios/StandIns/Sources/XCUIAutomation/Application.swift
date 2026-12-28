import CoreLocation
@_exported import Foundation
@_exported import FoundationGaps
import UIKit
import XCTest

@MainActor
public final class XCUIApplication: XCUIElement {
    public enum State: UInt, Sendable {
        case unknown, notRunning, runningBackgroundSuspended, runningBackground, runningForeground
    }

    public override init() {}
    public init(bundleIdentifier: String) {}
    public var launchArguments: [String] = []
    public var launchEnvironment: [String: String] = [:]
    public var state: State { .unknown }
    public func launch() {}
    public func activate() {}
    public func terminate() {}
    public func open(_ url: URL) {}
    public func wait(for state: State, timeout: TimeInterval) -> Bool { false }
    public func performAccessibilityAudit(
        for types: XCUIAccessibilityAuditType = .all,
        _ issueHandler: ((XCUIAccessibilityAuditIssue) throws -> Bool)? = nil
    ) throws {}
}

public struct XCUIAccessibilityAuditType: OptionSet, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let contrast = Self(rawValue: 1)
    public static let elementDetection = Self(rawValue: 2)
    public static let hitRegion = Self(rawValue: 4)
    public static let sufficientElementDescription = Self(rawValue: 8)
    public static let dynamicType = Self(rawValue: 16)
    public static let textClipped = Self(rawValue: 32)
    public static let trait = Self(rawValue: 64)
    public static let all = Self(rawValue: 127)
}

@MainActor
public final class XCUIAccessibilityAuditIssue {
    init() {}
    public var element: XCUIElement? { nil }
    public var compactDescription: String { "" }
    public var detailedDescription: String { "" }
    public var auditType: XCUIAccessibilityAuditType { .all }
}

@MainActor
public final class XCUIDevice {
    public enum Button: Int, Sendable {
        case home = 1
        case action = 4
        case camera = 5
    }

    public static let shared = XCUIDevice()
    init() {}
    public var location: XCUILocation?
    public func press(_ button: Button) {}
    public let system = XCUISystem()
}

@MainActor
public final class XCUISystem {
    nonisolated init() {}
    public func open(_ url: URL) {}
}

public final class XCUILocation {
    public init(location: CLLocation) {}
}

@MainActor
public protocol XCUIScreenshotProviding { func screenshot() -> XCUIScreenshot }

@MainActor
public final class XCUIScreen: XCUIScreenshotProviding {
    public static let main = XCUIScreen()
    init() {}
    public func screenshot() -> XCUIScreenshot { XCUIScreenshot() }
}

public final class XCUIScreenshot {
    public let image = UIImage()
    public let pngRepresentation = Data()
}

public final class XCTAttachment {
    public enum Lifetime: Sendable { case deleteOnSuccess, keepAlways }

    public var name: String?
    public var lifetime = Lifetime.deleteOnSuccess

    public init(string: String) {}
    public init(screenshot: XCUIScreenshot) {}
    public init(image: UIImage) {}
    public init(data: Data) {}
    public init(data: Data, uniformTypeIdentifier: String) {}
}

extension XCTestCase {
    public func add(_ attachment: XCTAttachment) {}
}
