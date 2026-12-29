import SwiftUI

/// The end of a bar in its rack with a plate for each set or rep: blue for what the lifter does now, white for what
/// there is room to add. It says nothing to VoiceOver: the words under it do.
struct SetBar: View {
    let done: Int
    let toGo: Int
    let light: TrailLight

    private static let white = PlateSlab.Inks(PlateColor.white)
    private static let blue = PlateSlab.Inks(Palette.accent)

    var body: some View {
        Arriving { progress in
            Canvas { context, size in paint(SetBarShape(size: size, count: done + toGo), at: progress, in: context) }
        }
        .accessibilityHidden(true)
    }

    private func paint(_ shape: SetBarShape, at progress: Double, in context: GraphicsContext) {
        let steel = Gradient(colors: [light.steel.bright, light.steel.face, light.steel.dark])
        for post in shape.posts {
            box(post, 2, .init(colors: [light.steel.dark, light.line]), in: context)
            box(shape.base(under: post), 3, .init(colors: [light.line, light.line]), in: context)
        }
        for (rect, corner) in [(shape.bar, 3), (shape.sleeve, 4), (shape.collar, 3)] as [(CGRect, CGFloat)] {
            box(rect, corner, steel, in: context)
        }
        for place in 0..<shape.count {
            // The lifter's own slide on from the end; the room beside them is there from the start.
            let share = place < done ? Turns.share(place, of: done, at: progress) : 1
            guard share > 0 else { continue }
            let plate = shape.plate(place)
            var placed = context
            placed.translateBy(
                x: plate.midX + (shape.sleeve.maxX - plate.midX) * (1 - share) * (1 - share), y: plate.midY)
            PlateSlab(width: plate.width, height: plate.height, inks: place < done ? Self.blue : Self.white)
                .paint(in: placed)
        }
    }

    private func box(_ rect: CGRect, _ corner: CGFloat, _ inks: Gradient, in context: GraphicsContext) {
        let outline = Path(roundedRect: rect, cornerRadius: corner)
        context.fill(
            outline,
            with: .linearGradient(
                inks, startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
        context.stroke(outline, with: .color(light.line.opacity(0.6)), lineWidth: 0.8)
    }
}

/// Where the bar, its rack and each plate go.
struct SetBarShape {
    let size: CGSize
    let count: Int

    static let height: CGFloat = 122
    private static let start: CGFloat = 46
    private static let end: CGFloat = 16
    private static let gap: CGFloat = 1.5
    private static let thickest: CGFloat = 30
    private static let tall: CGFloat = 104

    /// The bar's height over the ground, so a plate clears it.
    private var middle: CGFloat { size.height - 60 }

    /// Off the page's edge up to the collar.
    var bar: CGRect { CGRect(x: -10, y: middle - 7, width: 54, height: 14) }
    var collar: CGRect { CGRect(x: 36, y: middle - 20, width: 9, height: 40) }
    var sleeve: CGRect {
        CGRect(x: Self.start - 1, y: middle - 10, width: max(size.width - Self.start - Self.end, 0), height: 20)
    }

    func plate(_ place: Int) -> CGRect {
        let room = max(sleeve.width - 10, 0)
        let width = max(min(room / CGFloat(max(count, 1)) - Self.gap, Self.thickest), 1)
        return CGRect(
            x: Self.start + 1 + (width + Self.gap) * CGFloat(place), y: middle - Self.tall / 2, width: width,
            height: Self.tall)
    }

    var posts: [CGRect] {
        [0.23, 0.8].map { CGRect(x: size.width * $0 - 6, y: middle, width: 12, height: size.height - middle) }
    }

    func base(under post: CGRect) -> CGRect {
        CGRect(x: post.midX - 20, y: size.height - 3, width: 40, height: 6)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([(6, 4), (8, 3), (3, 1), (18, 6)], id: \.0) { done, toGo in
            SetBar(done: done, toGo: toGo, light: .day).frame(height: SetBarShape.height)
        }
    }
    .background(TrailLight.color(0x9CCFE8))
}
