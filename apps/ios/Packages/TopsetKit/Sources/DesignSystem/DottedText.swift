import Foundation
import SwiftUI

/// Facts with a dot between them, "4 × 6–8 @ 7–8 · 3:00 rest". Where they need
/// a second line it breaks between two facts and drops the dot there, so a line
/// never ends on a dot and "6 days left" never splits.
/// Not in a row held to one line: use `Text` there, because the facts after a break would be dropped.
public struct DottedText: View {
    static let dot = " · "

    private let line: String

    public init(verbatim line: String) {
        self.line = line
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Self.prepared(line), id: \.self) { Text(verbatim: $0) }
        }
    }

    /// The ways worked out once for each line, so drawing a row again only reads them.
    @MainActor static func prepared(_ line: String) -> [String] {
        if let known = known.object(forKey: line as NSString) { return known.ways }
        let ways = Ways(ways(line))
        known.setObject(ways, forKey: line as NSString)
        return ways.ways
    }

    @MainActor private static let known: NSCache<NSString, Ways> = {
        let cache = NSCache<NSString, Ways>()
        cache.countLimit = 500
        return cache
    }()

    private final class Ways {
        let ways: [String]

        init(_ ways: [String]) { self.ways = ways }
    }

    /// Every way to set the line, best first: the fewest breaks, then the
    /// fullest first line. The last is for a fact too long for a line of its
    /// own: it wraps like any text, but its short facts stay whole.
    static func ways(_ line: String) -> [String] {
        let facts = line.components(separatedBy: dot)
        guard facts.count > 1 else { return [line] }
        let gaps = facts.count - 1
        // Past five facts the ways double too often to be worth measuring.
        guard gaps <= 4 else { return [line, whole(facts)] }
        // Bit n of a way is a break after fact n.
        let breaks = (0..<(1 << gaps)).sorted {
            ($0.nonzeroBitCount, -$0.trailingZeroBitCount) < ($1.nonzeroBitCount, -$1.trailingZeroBitCount)
        }
        return breaks.map { way in
            facts.indices.dropFirst().reduce(facts[0]) { text, next in
                text + (way & (1 << (next - 1)) == 0 ? dot : "\n") + facts[next]
            }
        } + [whole(facts)]
    }

    /// A fact this short is never split.
    private static let short = 16

    private static func whole(_ facts: [String]) -> String {
        facts.map { $0.count <= short ? $0.replacingOccurrences(of: " ", with: "\u{A0}") : $0 }
            .joined(separator: "\u{A0}· ")
    }
}

#Preview {
    let line = "All cardio with Maya and Priya · 6 days left"
    VStack(alignment: .leading, spacing: Space.s4) {
        ForEach([360, 250, 150], id: \.self) { width in
            DottedText(verbatim: line).font(.topsetFootnote).frame(width: width, alignment: .leading)
        }
    }
    .padding(Space.s4)
}
