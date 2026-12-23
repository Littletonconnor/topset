import SwiftUI
import UIKit

/// An exercise's drawing, large, standing in a landscape in the light of the
/// hour: what the lifter is about to do. It fills its frame, so the frame
/// sets how large the lifter is. It says nothing to VoiceOver: the words
/// beside it do.
public struct LiftScene: View {
    private let exerciseID: String
    private let light: TrailLight
    private let across: CGFloat
    private let share: CGFloat

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - light: the hour the scene is in.
    ///   - across: where the lifter stands, from 0 at the leading edge to 1.
    ///   - share: how much of the height the drawing takes, less where words need the sky.
    public init(_ exerciseID: String, light: TrailLight, across: CGFloat = 0.5, share: CGFloat = 0.92) {
        self.exerciseID = exerciseID
        self.light = light
        self.across = across
        self.share = share
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = LiftSceneLayout(size: proxy.size, across: across, share: share)
            let name = ExerciseIconMap.drawing(for: exerciseID)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in paint(layout, in: context) }
                Image("exercise-\(name)", bundle: .module)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    // By day the drawing's greys are too close to the sky.
                    .colorMultiply(light == .day ? Color(red: 0.62, green: 0.68, blue: 0.76) : .white)
                    .environment(\.colorScheme, light == .day ? .light : .dark)
                    .frame(width: layout.figure, height: layout.figure)
                    .offset(layout.place(feet: DrawingFeet.height(of: name)))
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func paint(_ layout: LiftSceneLayout, in context: GraphicsContext) {
        let size = layout.size
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: layout.ground)))
        if light == .night {
            for star in layout.stars { context.fill(Path(ellipseIn: star), with: .color(.white.opacity(0.75))) }
        }
        context.fill(Path(ellipseIn: layout.sun), with: .color(light.sun))
        for ridge in 0..<2 {
            context.fill(layout.below { layout.ridge(ridge, at: $0) }, with: .color(light.hills[ridge]))
        }
        context.fill(
            layout.below { layout.floor(at: $0) },
            with: .linearGradient(
                Gradient(colors: light.ground), startPoint: CGPoint(x: 0, y: layout.ground - 10),
                endPoint: CGPoint(x: 0, y: size.height + 10)))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 3))
            layer.fill(Path(ellipseIn: layout.shadow), with: .color(.black.opacity(0.22)))
        }
    }
}

/// Where everything in the scene goes.
struct LiftSceneLayout: Equatable {
    let size: CGSize
    let across: CGFloat
    var share: CGFloat = 0.92

    /// The drawing's square side.
    var figure: CGFloat { min(size.height * share, size.width * 0.8) }
    /// Where the lifter's feet are.
    var ground: CGFloat { size.height * 0.9 }

    /// Moves the drawing so its lowest line, `feet` of the way down it, is on the ground.
    func place(feet: CGFloat) -> CGSize {
        CGSize(width: size.width * across - figure / 2, height: ground - figure * feet)
    }

    var shadow: CGRect {
        CGRect(x: size.width * across - figure * 0.4, y: ground - 3, width: figure * 0.8, height: 7)
    }

    /// Away from the lifter, so it never shines through them.
    var sun: CGRect {
        let side = min(34, size.height * 0.24)
        let middle = size.width * (across > 0.45 ? across - 0.38 : across + 0.42)
        return CGRect(x: middle - side / 2, y: size.height * 0.16, width: side, height: side)
    }

    var stars: [CGRect] {
        [(0.06, 0.34), (0.22, 0.1), (0.4, 0.2), (0.7, 0.12), (0.83, 0.3), (0.95, 0.14)].map { x, y in
            CGRect(x: size.width * x, y: size.height * y, width: 2.2, height: 2.2)
        }
    }

    /// The hills behind: 0 is the far one.
    func ridge(_ index: Int, at x: CGFloat) -> CGFloat {
        let turn: CGFloat = x / max(size.width, 1)
        let base: CGFloat = [0.60, 0.74][index]
        let swell: CGFloat = [0.10, 0.07][index]
        let waves: CGFloat = [6.9, 10.4][index]
        let hill: CGFloat = swell * sin(turn * waves + CGFloat(index) * 2.4 + 0.6)
        return size.height * (base - hill - 0.02 * sin(turn * 19))
    }

    func floor(at x: CGFloat) -> CGFloat {
        size.height * (0.84 + 0.012 * sin(x / max(size.width, 1) * 5.2))
    }

    /// Everything under a line across the picture.
    func below(_ line: (CGFloat) -> CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0, through: size.width + 6, by: 6) {
                path.addLine(to: CGPoint(x: x, y: line(x)))
            }
            path.addLine(to: CGPoint(x: size.width + 6, y: size.height))
            path.closeSubpath()
        }
    }
}

/// How far down its square each drawing goes. The drawings leave different
/// room under the lifter, and a lifter must stand on the ground.
enum DrawingFeet {
    private static var known: [String: CGFloat] = [:]
    private static let side = 48

    /// From 0 at the top to 1 at the bottom, found once per drawing from a
    /// small copy of it.
    static func height(of drawing: String) -> CGFloat {
        if let height = known[drawing] { return height }
        let height = measure(drawing) ?? 1
        known[drawing] = height
        return height
    }

    static func measure(_ drawing: String) -> CGFloat? {
        guard let image = UIImage(named: "exercise-\(drawing)", in: ExerciseIconMap.bundle, with: nil) else {
            return nil
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let square = CGRect(x: 0, y: 0, width: side, height: side)
        let small = UIGraphicsImageRenderer(size: square.size, format: format).image { _ in image.draw(in: square) }
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer in
            guard let small = small.cgImage,
                let context = CGContext(
                    data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(small, in: square)
            return true
        }
        guard drawn else { return nil }
        let lowest = (0..<side).last { row in
            (0..<side).contains { pixels[(row * side + $0) * 4 + 3] > 60 }
        }
        return lowest.map { CGFloat($0 + 1) / CGFloat(side) }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            LiftScene("pull-up", light: light, across: 0.6)
                .frame(height: 148)
                .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
