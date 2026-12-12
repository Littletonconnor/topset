import SwiftUI

/// One day's changes in a review: "Monday · Squat" with a count beside it,
/// the changed exercises in a card, and one quiet line for the rest.
public struct ReviewDayCard<Rows: View>: View {
    private let title: String
    private let side: String
    private let unchanged: Int
    private let rows: Rows

    public init(_ title: String, side: String, unchanged: Int = 0, @ViewBuilder rows: () -> Rows) {
        self.title = title
        self.side = side
        self.unchanged = unchanged
        self.rows = rows()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: title).font(.topsetTitle3).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text(verbatim: side).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s1)
            .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                Group(subviews: rows) { subviews in
                    ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                        if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                        subview
                    }
                }
                if unchanged > 0 {
                    Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    Text(verbatim: unchanged == 1 ? "1 more, unchanged" : "\(unchanged) more, unchanged")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .padding(.horizontal, Space.s4)
                }
            }
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        }
    }
}

#Preview {
    ReviewDayCard("Monday · Squat", side: "1 change", unchanged: 5) {
        ExerciseChangeRow(.added, exerciseID: "t-bar-row", name: "T-Bar Row", after: "3 × 4–6 @ 8")
    }
    .padding()
    .background(Palette.bg)
}
