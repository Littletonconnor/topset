import DesignSystem
import SwiftUI

/// The words on the ground under a lift's dots: the dates, each under its own
/// dots, and how often the lift is done.
struct SkyGround: View {
    /// Nil with nothing to say yet; the lines keep their height.
    let picture: SkyPicture?
    let width: CGFloat
    let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if !typeSize.isAccessibilitySize { dates }
            frequency
                .font(.topsetBody)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The months, or the first and last day, each under its dots.
    private var dates: some View {
        ZStack(alignment: .topLeading) {
            // The line keeps its height with nothing on it.
            Text(verbatim: " ")
            if let picture {
                let dates = picture.dates
                ForEach(dates.months) { month in
                    Text(verbatim: month.label).offset(x: picture.plot.across(month.date))
                }
                if let first = dates.first {
                    Text(verbatim: first).padding(.leading, Space.s5)
                }
                if let last = dates.last {
                    // Centred under its dot, which stands `trailing` in from the edge.
                    Text(verbatim: last)
                        .frame(width: 2 * SkyPlot.trailing)
                        .offset(x: width - 2 * SkyPlot.trailing)
                }
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(light.groundInk)
        .inFixedShape()
        .accessibilityHidden(true)
    }

    /// "48 of 51 weeks · 56 workouts", or how many there are while there are too few weeks to count.
    private var frequency: Text {
        guard let lift = picture?.lift, !lift.dots.isEmpty else { return Text(verbatim: " ") }
        let often = lift.frequency
        let count = Text(verbatim: "\(often.value) \(often.unit)").fontWeight(.semibold)
        guard often.countsWeeks, !typeSize.isAccessibilitySize else { return count }
        return Text("\(count) · \(Text(verbatim: often.detail))")
    }
}
