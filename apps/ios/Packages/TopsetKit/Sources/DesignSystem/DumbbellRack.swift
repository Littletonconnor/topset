import SwiftUI

/// Every dumbbell a gym has on its rack, heads to the front with the weight on each, the lightest at the top. It says
/// nothing to VoiceOver: the words over it do.
struct DumbbellRack: View {
    private let weights: [String]
    private let light: TrailLight

    /// - Parameter weights: "5", "10" and on up, lightest first.
    init(_ weights: [String], light: TrailLight) {
        self.weights = weights
        self.light = light
    }

    var body: some View {
        Canvas { context, size in
            let shape = DumbbellRackShape(width: size.width, count: weights.count)
            for x in [DumbbellRackShape.margin, size.width - DumbbellRackShape.margin] {
                post(at: x, height: size.height, in: context)
            }
            var left = weights[...]
            for (shelf, count) in shape.shelves.enumerated() {
                let top = DumbbellRackShape.top(shelf)
                for place in 0..<count {
                    guard let weight = left.popFirst() else { break }
                    let radius = shape.radius(shelf)
                    head(
                        weight, radius: radius, at: CGPoint(x: shape.across(place, of: count), y: top - radius * 0.94),
                        in: context)
                }
                self.shelf(at: top, width: size.width, in: context)
            }
        }
        .accessibilityHidden(true)
    }

    private var kit: Color { RackInks(light).kit }

    private func post(at x: CGFloat, height: CGFloat, in context: GraphicsContext) {
        context.fill(
            Path(roundedRect: CGRect(x: x - 5, y: 0, width: 10, height: height), cornerRadius: 3), with: .color(kit))
        context.fill(
            Path(CGRect(x: x - 3.6, y: 3, width: 1.6, height: height - 6)),
            with: .color(kit.mix(with: .white, by: 0.35)))
        context.fill(
            Path(roundedRect: CGRect(x: x - 13, y: height - 3, width: 26, height: 6), cornerRadius: 3),
            with: .color(kit))
    }

    private func shelf(at top: CGFloat, width: CGFloat, in context: GraphicsContext) {
        let left = DumbbellRackShape.margin - 5
        context.fill(
            Path(roundedRect: CGRect(x: left, y: top + 2, width: width - left * 2, height: 11), cornerRadius: 3),
            with: .color(kit))
        context.fill(
            Path(roundedRect: CGRect(x: left + 4, y: top - 1, width: width - left * 2 - 8, height: 4), cornerRadius: 2),
            with: .color(kit.mix(with: .white, by: 0.45)))
    }

    /// An eight-sided head with its weight on a blue cap.
    private func head(_ weight: String, radius: CGFloat, at middle: CGPoint, in context: GraphicsContext) {
        let corners = (0..<8).map { corner in
            let angle = (Double(corner) + 0.5) * .pi / 4
            return CGPoint(x: middle.x + radius * cos(angle), y: middle.y + radius * sin(angle))
        }
        let rubber = LandPainter.shape(corners)
        context.fill(
            rubber,
            with: LandPainter.down(
                [0x4B6572, 0x1D3541, 0x0A1E27].map(TrailLight.color), from: middle.y - radius, to: middle.y + radius))
        context.stroke(
            rubber, with: .color(TrailLight.color(0x04121C).opacity(0.85)),
            style: StrokeStyle(lineWidth: 1, lineJoin: .round))
        let blue = PlateSlab.Inks(Palette.accent)
        context.fill(
            Path(ellipseIn: CGRect(center: middle, radius: radius * 0.72)),
            with: LandPainter.down([blue.face, blue.shade], from: middle.y - radius, to: middle.y + radius * 1.6))
        context.draw(
            Text(verbatim: weight)
                .font(.system(size: radius * (weight.count > 3 ? 0.56 : weight.count > 2 ? 0.7 : 0.82), weight: .bold))
                .foregroundStyle(.white),
            at: middle)
    }
}

#Preview {
    DumbbellRack(stride(from: 5, through: 100, by: 5).map { "\($0)" }, light: .day)
        .frame(height: DumbbellRackShape.height)
        .background(Color.cyan)
}
