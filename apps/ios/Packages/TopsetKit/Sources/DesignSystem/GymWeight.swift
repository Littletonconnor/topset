import SwiftUI

/// A weight that isn't a barbell, as it looks in the gym with its number on
/// it: a dumbbell, a kettlebell, a ball, or a stack with the pin in. Pictures from
/// the same camera and light as the bar. When the weight changes the old one
/// is lifted away and the new one lands, and a stack's pin moves. It says
/// nothing to VoiceOver: the words beside it do.
public struct GymWeight: View {
    public enum Kind: CaseIterable, Sendable {
        case dumbbell, kettlebell, stack, ball
    }

    private let kind: Kind
    private let label: String
    private let share: Double
    @State private var before = ""
    /// How many changes there have been, and how many have played.
    @State private var changes = 0
    @State private var played = 0.0

    /// - Parameters:
    ///   - label: the number to print on it, in the lifter's unit.
    ///   - share: for a stack, how far down the pin goes, from 0 to 1.
    public init(_ kind: Kind, label: String, share: Double = 0) {
        self.kind = kind
        self.label = label
        self.share = share
    }

    static func hasPicture(_ name: String) -> Bool { UIImage(named: "gear-\(name)", in: .module, with: nil) != nil }

    public var body: some View {
        GymWeightDrawing(
            kind: kind, label: label, before: before, row: Double(StackLayout.row(share)),
            progress: played - Double(changes) + 1
        )
        .motion(.layout, value: share)
        .onChange(of: label) { old, _ in
            guard kind != .stack else { return }
            before = old
            changes += 1
            Motion.animate(.weight) { played = Double(changes) }
        }
        .accessibilityHidden(true)
    }
}

/// Where the parts of the weight stack are in its picture, in pixels.
enum StackLayout {
    static let rows = 8
    static let size = CGSize(width: 564, height: 932)
    /// The middle of the top plate.
    static let origin = CGPoint(x: 282, y: 420)
    static let rowHeight: CGFloat = 62.9

    /// The plate the pin goes under: never the last, so the picture always
    /// shows some of the stack left behind.
    static func row(_ share: Double) -> Int {
        min(max(Int((share * Double(rows)).rounded()) - 1, 0), rows - 2)
    }

    /// A point in the picture from millimetres in the stack: across, up and toward the lifter.
    static func point(_ across: CGFloat, _ up: CGFloat, _ near: CGFloat) -> CGPoint {
        CGPoint(
            x: origin.x + (0.866 * across + 0.5 * near) * 2.2,
            y: origin.y - (0.0868 * across + 0.985 * up - 0.15 * near) * 2.2)
    }
}

private struct GymWeightDrawing: View, Animatable {
    let kind: GymWeight.Kind
    let label: String
    /// The number on the weight it takes the place of.
    let before: String
    /// The plate the pin is in, part of the way while it moves.
    var row: Double
    var progress: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(row, progress) }
        set {
            row = newValue.first
            progress = newValue.second
        }
    }

    var body: some View {
        Canvas { context, size in
            let change = LoadChange(kept: 0, leaving: 1, coming: 1, progress: progress)
            var moved = context
            if change.gone < 1 {
                moved.opacity = 1 - change.gone
                moved.translateBy(x: 0, y: -CGFloat(change.gone) * size.height * 0.16)
                weight(before, in: moved, size: size)
            } else {
                let falling = change.settled == 1 ? 1 : change.falling ?? 0
                moved.opacity = min(1, falling * 6)
                moved.translateBy(
                    x: 0, y: -LoadChange.height(falling: falling) * size.height * 0.6 + change.give * Self.give)
                weight(label, in: moved, size: size)
            }
        }
    }

    /// The token's spring runs past its end by about half a percent.
    private static let give: CGFloat = 300

    private func weight(_ label: String, in context: GraphicsContext, size: CGSize) {
        switch kind {
        case .dumbbell: dumbbell(label, in: context, size: size)
        case .kettlebell: kettlebell(label, in: context, size: size)
        case .stack: stack(in: context, size: size)
        case .ball: ball(label, in: context, size: size)
        }
    }

    private func dumbbell(_ label: String, in context: GraphicsContext, size: CGSize) {
        let picture = CGSize(width: 900, height: 492)
        let context = fitted(picture, in: size, context: context)
        draw("dumbbell", in: context)
        // The number sits on the end that faces the lifter.
        var end = context
        end.concatenate(CGAffineTransform(a: 0.5, b: 0.15, c: 0, d: 0.985, tx: 93, ty: 282))
        GearLetters(words: label, size: 128, width: 250).paint(in: end)
    }

    private func kettlebell(_ label: String, in context: GraphicsContext, size: CGSize) {
        let context = fitted(CGSize(width: 530, height: 801), in: size, context: context)
        draw("kettlebell", in: context)
        var front = context
        front.translateBy(x: 265, y: 600)
        GearLetters(words: label, size: 116, width: 214).paint(in: front)
    }

    private func ball(_ label: String, in context: GraphicsContext, size: CGSize) {
        let context = fitted(CGSize(width: 458, height: 457), in: size, context: context)
        draw("ball", in: context)
        var front = context
        front.translateBy(x: 231, y: 266)
        GearLetters(words: label, size: 92, width: 172).paint(in: front)
    }

    private func stack(in context: GraphicsContext, size: CGSize) {
        // The rods run off the top, so the plates can be larger.
        var context = context
        let scale = size.height / 700
        context.translateBy(x: size.width / 2 - StackLayout.size.width / 2 * scale, y: -190 * scale)
        context.scaleBy(x: scale, y: scale)
        draw("stack-rest", in: context)
        var lifted = context
        lifted.clip(to: above(row))
        draw("stack-up", in: lifted)
        let height = -CGFloat(row) * StackLayout.rowHeight / 2.2 / 0.985
        let pin = StackLayout.point(0, height, 0)
        let image = context.resolve(Image("gear-stack-pin", bundle: .module))
        context.draw(image, in: CGRect(x: pin.x + 44, y: pin.y - 4, width: 107, height: 76))
        let spot = StackLayout.point(-62, height, 56)
        var front = context
        front.concatenate(CGAffineTransform(a: 0.866, b: -0.0868, c: 0, d: 0.985, tx: spot.x, ty: spot.y))
        GearLetters(words: label, size: 50, width: 120, ink: Palette.onPlate).paint(in: front)
    }

    /// The stack down to the bottom edge of a plate, round its two sides in sight.
    private func above(_ row: Double) -> Path {
        let edge = -CGFloat(row) * StackLayout.rowHeight / 2.2 / 0.985 - 14.5
        return Path { path in
            path.addLines([
                CGPoint(x: 0, y: 0), CGPoint(x: 0, y: StackLayout.point(-116, edge, -56).y),
                StackLayout.point(-116, edge, -56), StackLayout.point(-116, edge, 56),
                StackLayout.point(116, edge, 56),
                CGPoint(x: StackLayout.size.width, y: StackLayout.point(116, edge, 56).y),
                CGPoint(x: StackLayout.size.width, y: 0),
            ])
            path.closeSubpath()
        }
    }

    /// The context in the picture's own pixels, the picture centred in the frame.
    private func fitted(_ picture: CGSize, in size: CGSize, context: GraphicsContext) -> GraphicsContext {
        let scale = min(size.width / picture.width, size.height / (picture.height + 20))
        var context = context
        context.translateBy(
            x: (size.width - picture.width * scale) / 2, y: (size.height - (picture.height + 20) * scale) / 2)
        context.scaleBy(x: scale, y: scale)
        return context
    }

    private func draw(_ name: String, in context: GraphicsContext) {
        let image = context.resolve(Image("gear-\(name)", bundle: .module).interpolation(.high))
        context.draw(image, in: CGRect(origin: .zero, size: image.size))
    }
}

#Preview {
    HStack {
        GymWeight(.dumbbell, label: "55")
        GymWeight(.kettlebell, label: "53")
        GymWeight(.stack, label: "50", share: 0.4)
    }
    .frame(height: 150)
    .background(Palette.surface1)
}
