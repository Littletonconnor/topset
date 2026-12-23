import SwiftUI

/// A face or a mark with a point under it that touches the path.
struct TrailPin<Face: View>: View {
    @ViewBuilder let face: Face

    /// How tall the pin is for a face this size.
    static func height(_ faceSize: CGFloat) -> CGFloat { faceSize + 4 + 7 }

    var body: some View {
        VStack(spacing: -1) {
            face.padding(TrailCrowd.ring).background(.white, in: .circle)
            TrailPointer()
        }
        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
    }
}

/// The white point under a face.
struct TrailPointer: View {
    var body: some View {
        let size = TrailCrowd.pointer
        Path { path in
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: size.width, y: 0))
            path.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            path.closeSubpath()
        }
        .fill(.white)
        .frame(width: size.width, height: size.height)
    }
}
