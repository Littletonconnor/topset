import SwiftUI

/// A few lifts on their way to a goal: a pin for each with its plates on it, full at the goal, gold on top for what
/// went on lately, and a star over one that got there. The weight now and the lift stand on the ground under it.
public struct GoalPins: View {
    public struct Pin: Identifiable, Equatable, Sendable {
        /// A pin at its goal.
        public static let full = 12
        /// The plates a lift starts with, so no pin is ever bare.
        public static let start = 4

        public let id: String
        /// "Back Squat".
        let name: String
        /// "255".
        let weight: String
        let plates: Int
        let added: Int
        /// "10 lb to go", in gold once the goal is hit.
        let note: String?

        /// - Parameters:
        ///   - share: how far from its start to its goal, 0 to 1. Only 1 fills the pin.
        ///   - added: how much of `share` went on lately; any at all shows as one gold plate or more.
        ///   - note: how it is going, under the lift's name.
        public init(id: String, name: String, weight: String, share: Double, added: Double, note: String? = nil) {
            self.id = id
            self.name = name
            self.weight = weight
            self.note = note
            let steps = Double(Self.full - Self.start)
            let up = share >= 1 ? Int(steps) : min(max(Int((share * steps).rounded()), 0), Int(steps) - 1)
            let gold = added > 0 ? max(Int((added * steps).rounded()), 1) : 0
            // A gain too small to move the pin still shows, on the plates the lift started with.
            plates = Self.start + up
            self.added = min(gold, plates)
        }

        var isHit: Bool { plates == Self.full }
    }

    private let pins: [Pin]
    private let light: TrailLight
    private let height: CGFloat

    /// More pins than this leave no room for their names.
    public nonisolated static let most = 4

    /// - Parameter height: a full pin's, with room for its star.
    init(_ pins: [Pin], light: TrailLight, height: CGFloat) {
        self.pins = Array(pins.prefix(Self.most))
        self.light = light
        self.height = height
    }

    public var body: some View {
        Arriving { progress in
            Canvas { context, size in
                let shape = GoalPinsShape(size: size, pins: pins.count)
                for index in pins.indices { draw(index, shape, progress, in: context) }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    private func draw(_ index: Int, _ shape: GoalPinsShape, _ progress: Double, in context: GraphicsContext) {
        let pin = pins[index]
        let middle = shape.across(index)
        let post = CGRect(x: middle - 2, y: shape.top, width: 4, height: shape.size.height - shape.top)
        let steel = light.steel
        context.fill(
            Path(roundedRect: post, cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [steel.face, steel.bright, steel.dark]), startPoint: CGPoint(x: post.minX, y: 0),
                endPoint: CGPoint(x: post.maxX, y: 0)))
        let half = shape.plate.width * 0.3
        let foot = CGRect(x: middle - half, y: shape.size.height - 3, width: half * 2, height: 4)
        context.fill(Path(roundedRect: foot, cornerRadius: 2), with: .color(light.line))
        let share = Turns.share(index, of: pins.count, at: progress)
        for place in 0..<pin.plates {
            // The plates of before are there from the start; the gold ones slide on.
            let isAdded = place >= pin.plates - pin.added
            let on = isAdded ? share : 1
            guard on > 0 else { continue }
            let rect = shape.plate(index, place).offsetBy(dx: 0, dy: -CGFloat(1 - on) * 60)
            var placed = context
            placed.opacity = on
            StackPainter.fill(
                Path(roundedRect: rect, cornerRadius: min(4.5, rect.height * 0.36)), in: rect,
                isAdded ? StackPainter.addedPlate : StackPainter.plate, in: placed)
        }
        guard pin.isHit else { return }
        var star = context.resolve(Image(systemName: "star.fill"))
        star.shading = .color(Palette.recordShape)
        let place = CGRect(center: CGPoint(x: middle, y: shape.top - 12), radius: 9 * CGFloat(share))
        context.draw(star, in: place)
    }

    /// Each pin's weight and lift, for the ground under it.
    public struct Names: View {
        private let pins: [Pin]
        private let light: TrailLight
        private let hasLifts: Bool

        /// - Parameter hasLifts: the lift and how it is going under each weight; without, a list under the page says so.
        public init(_ pins: [Pin], light: TrailLight, hasLifts: Bool = true) {
            self.pins = Array(pins.prefix(GoalPins.most))
            self.light = light
            self.hasLifts = hasLifts
        }

        public var body: some View {
            HStack(alignment: .top, spacing: 0) {
                ForEach(pins) { pin in
                    VStack(spacing: 2) {
                        Text(verbatim: pin.weight).font(hasLifts ? .topsetTitle2 : .topsetHeadline).monospacedDigit()
                            .maxLines(1)
                        if hasLifts {
                            Text(verbatim: pin.name).font(.topsetFootnote).foregroundStyle(light.groundInk).maxLines(2)
                            if let note = pin.note {
                                Text(verbatim: note).font(.topsetFootnote.weight(.semibold)).maxLines(1)
                                    .foregroundStyle(pin.isHit ? TrailLight.gold : .white)
                            }
                        }
                    }
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 2)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text(verbatim: [pin.name, pin.weight, pin.note ?? ""].joined(separator: ", ")))
                }
            }
            .padding(.horizontal, GoalPinsShape.margin)
            .inFixedShape()
        }
    }
}

/// Where the pins and their plates go.
struct GoalPinsShape: Equatable {
    let size: CGSize
    let pins: Int

    static let margin: CGFloat = 12
    private static let star: CGFloat = 24
    private static let gap: CGFloat = 1.6

    /// The top of a pin, under its star.
    var top: CGFloat { Self.star }
    var plate: CGSize {
        let step = (size.width - Self.margin * 2) / CGFloat(max(pins, 1))
        let room = (size.height - top - 8) / CGFloat(GoalPins.Pin.full)
        return CGSize(width: min(step * 0.66, 62), height: room - Self.gap)
    }

    func across(_ pin: Int) -> CGFloat {
        Self.margin + (size.width - Self.margin * 2) / CGFloat(max(pins, 1)) * (CGFloat(pin) + 0.5)
    }

    /// A plate counted from the ground.
    func plate(_ pin: Int, _ place: Int) -> CGRect {
        let step = plate.height + Self.gap
        return CGRect(
            x: across(pin) - plate.width / 2, y: size.height - 3 - step * CGFloat(place + 1) + Self.gap,
            width: plate.width, height: plate.height)
    }
}

#Preview {
    let pins = [
        GoalPins.Pin(id: "a", name: "Back Squat", weight: "255", share: 0.7, added: 0.2),
        GoalPins.Pin(id: "b", name: "Bench Press", weight: "200", share: 1, added: 0.3),
    ]
    GoalPins(pins, light: .day, height: 164)
}
