import SwiftUI

/// A weight, reps or a time printed on a piece of gym gear, made smaller when it is long: "102.5".
struct GearLetters {
    let words: String
    let size: CGFloat
    /// The room it has.
    let width: CGFloat
    var ink: Color = Palette.onPlateLight

    /// Draws it with its middle at the start of `context`.
    func paint(in context: GraphicsContext) {
        let text = context.resolve(
            Text(verbatim: words).font(.system(size: size, weight: .bold)).foregroundStyle(ink))
        let wide = text.measure(in: CGSize(width: 2000, height: 2000)).width
        var fitted = context
        if wide > width { fitted.scaleBy(x: width / wide, y: width / wide) }
        fitted.draw(text, at: .zero)
    }
}
