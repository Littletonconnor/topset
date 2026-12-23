import SwiftUI

/// A weight that isn't a barbell, as it looks in the gym with its number on
/// it: a dumbbell, a kettlebell, or a stack with the pin in. Pictures from
/// the same camera and light as the bar. It says nothing to VoiceOver: the
/// words beside it do.
public struct GymWeight: View {
    public enum Kind: CaseIterable, Sendable {
        case dumbbell, kettlebell, stack
    }

    private let kind: Kind
    private let label: String
    private let share: Double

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
        GymWeightDrawing(kind: kind, label: label, row: Double(StackLayout.row(share)))
            .motion(.layout, value: share)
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
    /// The plate the pin is in, part of the way while it moves.
    var row: Double

    var animatableData: Double {
        get { row }
        set { row = newValue }
    }

    var body: some View {
        Canvas { context, size in
            switch kind {
            case .dumbbell: dumbbell(in: context, size: size)
            case .kettlebell: kettlebell(in: context, size: size)
            case .stack: stack(in: context, size: size)
            }
        }
    }

    private func dumbbell(in context: GraphicsContext, size: CGSize) {
        let picture = CGSize(width: 900, height: 492)
        let context = fitted(picture, in: size, context: context)
        shadow(CGRect(x: 90, y: 440, width: 730, height: 44), in: context)
        draw("dumbbell", in: context)
        // The number sits on the end that faces the lifter.
        var end = context
        end.concatenate(CGAffineTransform(a: 0.5, b: 0.15, c: 0, d: 0.985, tx: 93, ty: 282))
        number(size: 128, width: 250, in: end)
    }

    private func kettlebell(in context: GraphicsContext, size: CGSize) {
        let context = fitted(CGSize(width: 530, height: 801), in: size, context: context)
        shadow(CGRect(x: 90, y: 772, width: 350, height: 36), in: context)
        draw("kettlebell", in: context)
        var front = context
        front.translateBy(x: 265, y: 600)
        number(size: 116, width: 214, in: front)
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
        number(size: 50, width: 120, ink: Palette.onPlate, in: front)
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

    private func shadow(_ rect: CGRect, in context: GraphicsContext) {
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 14))
            layer.fill(Path(ellipseIn: rect), with: .color(.black.opacity(0.35)))
        }
    }

    /// The weight, made smaller when it is long: "102.5".
    private func number(
        size: CGFloat, width: CGFloat, ink: Color = Palette.onPlateLight, in context: GraphicsContext
    ) {
        let text = context.resolve(
            Text(verbatim: label).font(.system(size: size, weight: .bold)).foregroundStyle(ink))
        let wide = text.measure(in: CGSize(width: 2000, height: 2000)).width
        var fitted = context
        if wide > width { fitted.scaleBy(x: width / wide, y: width / wide) }
        fitted.draw(text, at: .zero)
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
