import SwiftUI

/// Three figures in one card under a review's title: how many changes, sets
/// a week before → after, and when it starts. Numbers are rounded and tabular.
/// At the accessibility text sizes each has a line of its own.
public struct ReviewSummary: View {
    public struct Cell: Hashable, Sendable {
        let label: String
        let value: String
        let before: String?
        let note: String?

        /// - Parameters:
        ///   - before: shown grey with an arrow before `value`.
        ///   - note: small text after `value`, as "+1".
        public init(_ label: String, value: String, before: String? = nil, note: String? = nil) {
            self.label = label
            self.value = value
            self.before = before
            self.note = note
        }
    }

    private let cells: [Cell]

    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ cells: [Cell]) {
        self.cells = cells
    }

    public var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                if index > 0 {
                    Rectangle().fill(Palette.separator).frame(width: isLarge ? nil : 0.5, height: isLarge ? 0.5 : nil)
                }
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: cell.label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        if let before = cell.before {
                            Text(verbatim: "\(before) →").foregroundStyle(Palette.ink2)
                        }
                        Text(verbatim: cell.value).foregroundStyle(Palette.ink)
                        if let note = cell.note {
                            Text(verbatim: note).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                        }
                    }
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .padding(Space.s4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .cardSurface()
    }
}

#Preview {
    ReviewSummary([
        .init("Exercises", value: "20", note: "+1"), .init("Sets a week", value: "65", before: "62"),
        .init("Starts", value: "Wk 3"),
    ])
    .padding()
    .background(Palette.bg)
}
