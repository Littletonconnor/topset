import SwiftUI

/// What was special about a run or walk in one card, a row each: a record
/// with the gold star, or the longest in a while with a green arrow.
public struct HighlightRows: View {
    /// One highlight, already in words.
    public struct Row: Equatable, Sendable {
        public let title: String
        /// "8:12, 9 s under your best"; nil when the title says it all.
        public let detail: String?
        public let isRecord: Bool

        public init(title: String, detail: String?, isRecord: Bool) {
            self.title = title
            self.detail = detail
            self.isRecord = isRecord
        }
    }

    private let rows: [Row]

    public init(_ rows: [Row]) { self.rows = rows }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                ForEach(rows, id: \.title) { row in
                    HStack(spacing: Space.s3) {
                        Image(systemName: row.isRecord ? "star.fill" : "arrow.up")
                            .font(.topsetHeadline)
                            .foregroundStyle(row.isRecord ? Palette.record : Palette.statusUp)
                            .inFixedShape()
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: row.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            if let detail = row.detail {
                                Text(verbatim: detail).font(.topsetFootnote).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
