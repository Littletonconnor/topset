import DesignSystem
import SwiftUI

/// What the lifter did last time, every working set, under what to do next:
/// "Last time · Mon, Dec 14" over "195 lb × 8, 8, 8", heaviest first.
struct LastTimeCard: View {
    let last: LiftPageFigures.LastTime

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                SectionLabel(verbatim: Self.label(last.date))
                SetLineView(line: last.line, style: .title3, stacked: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "Last time · Mon, Dec 14".
    static func label(_ date: Date) -> String {
        "\(String(localized: "Last time")) · \(date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))"
    }
}
