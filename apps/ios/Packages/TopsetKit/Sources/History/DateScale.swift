import Charts
import SwiftUI

/// The x axis's dates, when the chart is given them.
struct DateScale: ViewModifier {
    let dates: ClosedRange<Date>?

    func body(content: Content) -> some View {
        if let dates { content.chartXScale(domain: dates) } else { content }
    }
}
