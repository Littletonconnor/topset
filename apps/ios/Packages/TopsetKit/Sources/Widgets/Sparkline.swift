import DesignSystem
import SwiftUI

/// A lift's trend as one line, blue unless it is over a picture, with its latest point marked. Decorative:
/// the number beside it carries the meaning.
struct Sparkline: View {
    let values: [Double]
    var color = Palette.accentText

    var body: some View {
        GeometryReader { proxy in
            let points = Self.points(values, in: proxy.size)
            ZStack(alignment: .topLeading) {
                Path { path in path.addLines(points) }
                    .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle().fill(color).frame(width: 6, height: 6).position(last)
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// The values spread across `size`, highest at the top, with a point's
    /// margin so the end dot is not clipped.
    static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let low = values.min(), let high = values.max() else { return [] }
        let inset: CGFloat = 3
        let width = max(size.width - inset * 2, 0)
        let height = max(size.height - inset * 2, 0)
        let span = high - low
        return values.enumerated().map { index, value in
            let x = inset + width * CGFloat(index) / CGFloat(values.count - 1)
            let share = span > 0 ? (value - low) / span : 0.5
            return CGPoint(x: x, y: inset + height * (1 - CGFloat(share)))
        }
    }
}
