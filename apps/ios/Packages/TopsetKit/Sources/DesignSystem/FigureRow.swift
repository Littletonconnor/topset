import SwiftUI

/// A card's figures, two or three `StatFigure`s across; one under the other
/// at the accessibility text sizes, where a third of the width breaks a label
/// in two.
public struct FigureRow<Figures: View>: View {
    private let figures: Figures
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(@ViewBuilder figures: () -> Figures) {
        self.figures = figures()
    }

    public var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s4))
        layout { figures }
    }
}

#Preview {
    Card {
        FigureRow {
            StatFigure("Days", value: "2 of 4")
            StatFigure("Hard sets", value: "18")
            StatFigure("Ratings", value: "–")
        }
        .dynamicTypeSize(.accessibility3)
    }
    .padding()
}
