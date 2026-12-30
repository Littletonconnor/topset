import SwiftUI

extension GeometryProxy {
    /// Where something stands in this view, the same to the last digit wherever the view is on the screen.
    ///
    /// SwiftUI works an anchor out from places on the screen, so while a page scrolls or slides in, each frame finds it
    /// a billionth of a point from where it was. A sky drawn round it was drawn whole again every frame.
    public func settled(_ anchor: Anchor<CGRect>) -> CGRect { Self.settled(self[anchor]) }

    /// To the nearest 96th of a point, which keeps halves and thirds, and so every pixel, where they are.
    nonisolated static func settled(_ rect: CGRect) -> CGRect {
        func near(_ length: CGFloat) -> CGFloat { (length * 96).rounded() / 96 }
        return CGRect(x: near(rect.minX), y: near(rect.minY), width: near(rect.width), height: near(rect.height))
    }
}
