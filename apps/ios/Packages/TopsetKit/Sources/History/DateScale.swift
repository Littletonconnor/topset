import Charts
import SwiftUI

/// The x axis's dates, when the chart is given them, with room at the right
/// end so the last dot clears the y axis's labels.
struct DateScale: ViewModifier {
    let dates: ClosedRange<Date>?

    /// Room between the last dot and the y axis's labels.
    static let endPadding: CGFloat = 14

    func body(content: Content) -> some View {
        if let dates {
            content.chartXScale(domain: dates, range: .plotDimension(startPadding: 2, endPadding: Self.endPadding))
        } else {
            content.chartXScale(range: .plotDimension(startPadding: 2, endPadding: Self.endPadding))
        }
    }
}
