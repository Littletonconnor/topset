import SwiftUI

/// A month's name under its first week.
public struct RidgeMonth: Equatable, Sendable {
    let week: Int
    let name: String

    public init(week: Int, name: String) {
        self.week = week
        self.name = name
    }
}

/// Weeks of running and walking as a ridge: each week's distance is how high
/// it stands, and the lifter is at the end of it, on this week. The path to
/// this week is dotted, because the week is still going. Words go over the
/// sky, in the light's `ink`.
public struct MilesRidge<Marker: View>: View {
    private let weeks: [Double]
    private let months: [RidgeMonth]
    private let light: TrailLight
    private let onTap: (Int) -> Void
    private let marker: Marker

    /// - Parameters:
    ///   - weeks: each week's distance, oldest first, this week last.
    ///   - onTap: hands back the week tapped, the oldest being 0.
    ///   - marker: the lifter's face, 34 points.
    public init(
        weeks: [Double], months: [RidgeMonth], light: TrailLight, onTap: @escaping (Int) -> Void,
        @ViewBuilder marker: () -> Marker
    ) {
        self.weeks = weeks
        self.months = months
        self.light = light
        self.onTap = onTap
        self.marker = marker()
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = ClimbShape(size: proxy.size, weeks: Self.heights(weeks))
            let end = shape.point(Double(weeks.count - 1))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    ClimbPainter(shape: shape, light: light, reached: Double(weeks.count - 2), flagged: false)
                        .paint(in: context)
                }
                // A narrow last week keeps the face inside the picture.
                TrailPin(light: light, faceSize: 34, mine: true, sunOnRight: false) { marker }
                    .position(
                        TrailPin<Marker>.middle(
                            tip: CGPoint(x: min(end.x, proxy.size.width - 24), y: end.y - 3), faceSize: 34))
                ForEach(months, id: \.week) { month in
                    Text(verbatim: month.name)
                        .font(.topsetFootnote.weight(.medium))
                        .foregroundStyle(.white)
                        .inFixedShape()
                        .fixedSize()
                        .offset(x: shape.across(Double(month.week)) - 8, y: proxy.size.height - 26)
                }
            }
            .contentShape(.rect)
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    onTap(min(max(Int(tap.location.x / shape.column), 0), weeks.count - 1))
                })
        }
        .clipped()
    }

    /// Each week's height from 0 to 1, the longest being 1.
    static func heights(_ weeks: [Double]) -> [Double] {
        let longest = weeks.max() ?? 0
        return weeks.map { longest > 0 ? $0 / longest : 0 }
    }
}

#Preview {
    MilesRidge(
        weeks: [3, 5, 5.5, 4, 7, 8, 7, 0, 8.4, 9, 10, 12.6], months: [.init(week: 1, name: "Oct")], light: .dusk,
        onTap: { _ in }
    ) {
        Circle().fill(Palette.plateBlue).frame(width: 34, height: 34)
    }
    .frame(height: 280)
}
