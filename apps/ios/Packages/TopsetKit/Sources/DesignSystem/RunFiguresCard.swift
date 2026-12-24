import SwiftUI

/// A piece of cardio's numbers in one card, most important first: time largest,
/// then distance where there is one, then the small figures under a line, three a row, or two
/// where two or four fill the rows. The finished page and a past one both use it.
public struct RunFiguresCard<Trailing: View>: View {
    private let time: String?
    private let distance: String?
    private let unit: String
    private let figures: [RunCardFigure]
    private let trailing: Trailing

    /// - Parameters:
    ///   - time: "15:06"; nil when only the distance was logged, which then leads.
    ///   - distance: "0.61", with `unit` "mi"; nil for a class.
    ///   - trailing: sits beside the distance, such as Edit, or in its place.
    public init(
        time: String?, distance: String?, unit: String, figures: [RunCardFigure],
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.time = time
        self.distance = distance
        self.unit = unit
        self.figures = figures
        self.trailing = trailing()
    }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                if let time {
                    Text(verbatim: time).runFigure(lead: true).foregroundStyle(Palette.ink)
                        .accessibilityLabel(Text("Time"))
                        .accessibilityValue(Text(verbatim: time))
                }
                if let distance {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                            Text(verbatim: distance).runFigure(lead: time == nil).foregroundStyle(Palette.ink)
                            Text(verbatim: unit).font(.topsetTitle3).foregroundStyle(Palette.ink2)
                        }
                        .accessibilityElement(children: .combine)
                        Spacer(minLength: Space.s2)
                        trailing
                    }
                } else {
                    trailing
                }
                if !figures.isEmpty {
                    Divider().overlay(Palette.separator).padding(.vertical, Space.s3)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: Space.s3) {
                        ForEach(figures, id: \.label) { figure in
                            StatFigure(
                                LocalizedStringKey(figure.label), value: figure.value, unit: figure.unit,
                                tint: figure.isHeart ? Palette.dataHRV : Palette.ink)
                        }
                    }
                }
            }
        }
    }

    private var columns: [GridItem] {
        let across = figures.count == 2 || figures.count == 4 ? 2 : 3
        return Array(repeating: GridItem(.flexible(), spacing: Space.s4, alignment: .topLeading), count: across)
    }
}

/// One small figure of a `RunFiguresCard`, already in words.
public struct RunCardFigure {
    let label: String
    let value: String
    let unit: String?
    let isHeart: Bool

    /// - Parameter isHeart: heart rate, which shows in its red.
    public init(label: String, value: String, unit: String?, isHeart: Bool) {
        self.label = label
        self.value = value
        self.unit = unit
        self.isHeart = isHeart
    }
}
