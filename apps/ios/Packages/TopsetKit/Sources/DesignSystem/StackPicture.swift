import SwiftUI

/// A `StackPainter`'s picture, its plates dropping onto their pins as it comes on screen.
struct StackPicture: View {
    /// Its `before` has the plates that are there from the start.
    let painter: StackPainter
    /// Anything drawn over the stacks.
    var over: (GraphicsContext) -> Void = { _ in }

    var body: some View {
        Arriving { progress in
            var now = painter
            now.landing = progress
            return Canvas { context, _ in
                now.paint(in: context)
                over(context)
            }
        }
    }
}
