import Foundation

/// A small reader for the XML inside a workbook: start tags with their
/// attributes, end tags and text, in order. Comments, the declaration and
/// processing instructions are passed over. Element names lose their
/// namespace prefix ("x:row" is "row"), since some writers add one;
/// attribute names keep theirs ("r:id").
struct XMLScanner {
    enum Event: Equatable {
        case start(String, [String: String])
        case end(String)
        case text(String)
    }

    enum Problem: Error, Equatable {
        /// A tag left open at the end of the file.
        case broken
    }

    private let bytes: [UInt8]
    private var at = 0

    init(_ data: Data) {
        bytes = [UInt8](data)
    }

    /// Calls `visit` with each event. A self-closing tag gives a start and an end.
    static func scan(_ data: Data, _ visit: (Event) -> Void) throws(Problem) {
        var scanner = XMLScanner(data)
        try scanner.run(visit)
    }

    private mutating func run(_ visit: (Event) -> Void) throws(Problem) {
        while at < bytes.count {
            guard bytes[at] == UInt8(ascii: "<") else {
                let start = at
                while at < bytes.count, bytes[at] != UInt8(ascii: "<") { at += 1 }
                visit(.text(Self.unescaped(bytes[start..<at])))
                continue
            }
            try tag(visit)
        }
    }

    private static let commentOpen = Array("<!--".utf8)
    private static let commentClose = Array("-->".utf8)
    private static let cdataOpen = Array("<![CDATA[".utf8)
    private static let cdataClose = Array("]]>".utf8)

    private mutating func tag(_ visit: (Event) -> Void) throws(Problem) {
        let next = at + 1 < bytes.count ? bytes[at + 1] : 0
        if next == UInt8(ascii: "!") || next == UInt8(ascii: "?") {
            if starts(with: Self.commentOpen) {
                try skip(past: Self.commentClose)
            } else if starts(with: Self.cdataOpen) {
                let start = at + Self.cdataOpen.count
                try skip(past: Self.cdataClose)
                visit(.text(Self.text(bytes[start..<(at - Self.cdataClose.count)])))
            } else {
                try skipTag()
            }
            return
        }
        let start = at + 1
        try skipTag()
        var inside = bytes[start..<(at - 1)]
        if next == UInt8(ascii: "/") {
            inside = inside.dropFirst()
            while let last = inside.last, Self.isSpace(last) { inside = inside.dropLast() }
            visit(.end(Self.localName(inside)))
            return
        }
        let closes = inside.last == UInt8(ascii: "/")
        if closes { inside = inside.dropLast() }
        let (name, attributes) = Self.element(inside)
        visit(.start(name, attributes))
        if closes { visit(.end(name)) }
    }

    private func starts(with marker: [UInt8]) -> Bool {
        at + marker.count <= bytes.count && bytes[at..<(at + marker.count)].elementsEqual(marker)
    }

    /// Moves past the next `marker`.
    private mutating func skip(past marker: [UInt8]) throws(Problem) {
        while at < bytes.count {
            if bytes[at] == marker[0], starts(with: marker) {
                at += marker.count
                return
            }
            at += 1
        }
        throw .broken
    }

    /// Moves past the ">" that ends a tag, honouring quotes so a ">" inside
    /// an attribute value doesn't end it.
    private mutating func skipTag() throws(Problem) {
        var quote: UInt8 = 0
        while at < bytes.count {
            let byte = bytes[at]
            at += 1
            if quote != 0 {
                if byte == quote { quote = 0 }
            } else if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "'") {
                quote = byte
            } else if byte == UInt8(ascii: ">") {
                return
            }
        }
        throw .broken
    }

    /// A start tag's name and attributes: `row r="1" spans="1:9"`.
    private static func element(_ inside: ArraySlice<UInt8>) -> (String, [String: String]) {
        var index = inside.startIndex
        while index < inside.endIndex, !isSpace(inside[index]) { index += 1 }
        let name = localName(inside[inside.startIndex..<index])
        var attributes: [String: String] = [:]
        while index < inside.endIndex {
            while index < inside.endIndex, isSpace(inside[index]) { index += 1 }
            let keyStart = index
            while index < inside.endIndex, inside[index] != UInt8(ascii: "="), !isSpace(inside[index]) { index += 1 }
            let key = text(inside[keyStart..<index])
            while index < inside.endIndex, inside[index] != UInt8(ascii: "\""), inside[index] != UInt8(ascii: "'") {
                index += 1
            }
            guard index < inside.endIndex else { break }
            let quote = inside[index]
            let valueStart = index + 1
            index = valueStart
            while index < inside.endIndex, inside[index] != quote { index += 1 }
            if !key.isEmpty { attributes[key] = unescaped(inside[valueStart..<min(index, inside.endIndex)]) }
            index += 1
        }
        return (name, attributes)
    }

    private static func isSpace(_ byte: UInt8) -> Bool {
        byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D
    }

    private static func localName(_ name: ArraySlice<UInt8>) -> String {
        guard let colon = name.lastIndex(of: UInt8(ascii: ":")) else { return text(name) }
        return text(name[(colon + 1)...])
    }

    static func text(_ slice: ArraySlice<UInt8>) -> String {
        String(decoding: slice, as: UTF8.self)
    }
}
