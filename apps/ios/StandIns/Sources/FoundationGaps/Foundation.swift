// What Apple's Foundation has and Linux's doesn't. Every target sees it without an import.
import Foundation

public typealias CFString = NSString
public typealias CFData = NSData
public typealias CFMutableData = NSMutableData
public typealias CFDictionary = NSDictionary
public typealias CFTypeRef = AnyObject
public typealias CFTimeInterval = Double

public struct LocalizedStringResource: Equatable, Codable, Sendable, ExpressibleByStringInterpolation {
    public let key: String

    public init(stringLiteral value: String) { key = value }
    public init(_ value: String.LocalizationValue, comment: StaticString? = nil) { key = value.text }
}

extension String {
    public struct LocalizationValue: Equatable, Codable, Sendable, ExpressibleByStringInterpolation {
        let text: String

        public init(stringLiteral value: String) { text = value }
        public init(_ value: String) { text = value }

        public struct StringInterpolation: StringInterpolationProtocol {
            var text = ""

            public init(literalCapacity: Int, interpolationCount: Int) {}
            public mutating func appendLiteral(_ literal: String) { text += literal }
            public mutating func appendInterpolation(_ value: String) { text += value }
            public mutating func appendInterpolation(_ value: some CustomStringConvertible) { text += "\(value)" }
            public mutating func appendInterpolation<T, F: FormatStyle>(_ value: T, format: F)
            where F.FormatInput == T, F.FormatOutput == String {
                text += format.format(value)
            }
        }

        public init(stringInterpolation: StringInterpolation) { text = stringInterpolation.text }
    }

    public init(
        localized value: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current,
        comment: StaticString? = nil
    ) {
        self = value.text
    }

    public init(localized resource: LocalizedStringResource) { self = resource.key }
}

extension URL {
    public static var applicationSupportDirectory: URL {
        temporaryDirectory.appending(path: "Application Support", directoryHint: .isDirectory)
    }

    public func startAccessingSecurityScopedResource() -> Bool { true }
    public func stopAccessingSecurityScopedResource() {}
}

public final class NSUserActivity: NSObject {
    public let activityType: String
    public var title: String?
    public var webpageURL: URL?
    public var userInfo: [AnyHashable: Any]?
    public var isEligibleForSearch = false
    public init(activityType: String) { self.activityType = activityType }
}
public let NSUserActivityTypeBrowsingWeb = "NSUserActivityTypeBrowsingWeb"

/// Linux's own returns `NSURL`s.
extension Bundle {
    public func urls(forResourcesWithExtension ext: String?, subdirectory path: String?) -> [URL]? {
        guard let folder = path.map({ resourceURL?.appending(path: $0) }) ?? resourceURL else { return nil }
        let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return files?.filter { ext == nil || $0.pathExtension == ext }
    }
}
public final class DispatchSerialQueue: SerialExecutor, @unchecked Sendable {
    let queue: DispatchQueue
    public init(label: String, qos: DispatchQoS = .default) { queue = DispatchQueue(label: label, qos: qos) }
    public func enqueue(_ job: consuming ExecutorJob) {
        let job = UnownedJob(job)
        queue.async { job.runSynchronously(on: self.asUnownedSerialExecutor()) }
    }
    public func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
}
extension FileManager {
    public func containerURL(forSecurityApplicationGroupIdentifier identifier: String) -> URL? { nil }
}
extension PersonNameComponents {
    public struct NameStyle: Sendable {
        public enum Style: Sendable { case short, medium, long, abbreviated }
        public static func name(style: Style) -> Self { Self() }
    }
    public func formatted(_ style: NameStyle) -> String {
        [givenName, familyName].compactMap(\.self).joined(separator: " ")
    }
}
public final class ListFormatter: Formatter {
    public static func localizedString(byJoining strings: [String]) -> String { strings.formatted(.list(type: .and)) }
    public func string(from items: [Any]) -> String? { items.map { "\($0)" }.formatted(.list(type: .and)) }
}
extension NotificationCenter {
    public func notifications(named name: Notification.Name, object: AnyObject? = nil) -> AsyncStream<Notification> {
        AsyncStream { $0.finish() }
    }
}

public struct CGVector: Hashable, Codable, Sendable {
    public static let zero = CGVector(dx: 0, dy: 0)
    public var dx: CGFloat
    public var dy: CGFloat
    public init(dx: CGFloat, dy: CGFloat) {
        self.dx = dx
        self.dy = dy
    }
}
