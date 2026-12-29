import Foundation
import Synchronization

/// How many things in one answer this build couldn't read and left out, for the log.
public final class SkippedCount: Sendable {
    /// Where a decoder carries it.
    public static let key = CodingUserInfoKey(rawValue: "topset.skipped")

    private let count = Mutex(0)

    public init() {}

    public var value: Int { count.withLock { $0 } }

    fileprivate func add() { count.withLock { $0 += 1 } }
}

/// A list from a server that can be newer than this build. A challenge, trophy or award of a kind this build
/// doesn't know is left out and counted, so it never hides the ones it does.
public struct KnownList<Element: Decodable>: Decodable {
    public let elements: [Element]

    /// Decodes to nothing; reading one moves past an element that failed.
    private struct Skipped: Decodable {}

    public init(from decoder: any Decoder) throws {
        let skipped = SkippedCount.key.flatMap { decoder.userInfo[$0] as? SkippedCount }
        var items = try decoder.unkeyedContainer()
        var elements: [Element] = []
        while !items.isAtEnd {
            if let element = try? items.decode(Element.self) {
                elements.append(element)
            } else {
                // A failed decode leaves the cursor where it was.
                _ = try items.decode(Skipped.self)
                skipped?.add()
            }
        }
        self.elements = elements
    }
}

extension KnownList: Sendable where Element: Sendable {}

extension KeyedDecodingContainer {
    /// The items of a list this build can read.
    func known<Element: Decodable>(_: Element.Type, forKey key: Key) throws -> [Element] {
        try decode(KnownList<Element>.self, forKey: key).elements
    }
}
