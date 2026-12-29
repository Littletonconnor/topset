import SwiftUI

/// A lift over time as loading pins side by side: the taller the stack, the heavier the lift, with gold on top for what
/// was added. A number stands over a pin; `Names` puts the dates on the ground under them.
public struct LoadPins: View {
    public nonisolated struct Pin: Identifiable, Equatable, Sendable {
        public let id: Int
        /// How much of a full pin it fills, from 0 for a bare one to 1.
        let height: Double
        let plates: Int
        /// Plates of those on top that are new.
        let added: Int
        /// The share of the stack they take.
        let gold: Double
        /// "215", over the pin.
        let number: String?
        /// The number stands there while no pin is touched.
        let showsNumber: Bool
        /// "Dec 7", "J" or "2025", on the ground.
        let name: String?
        /// "× 8", under the name.
        let note: String?
        /// A dot under the name for each workout.
        let dots: Int

        /// - Parameters:
        ///   - value: what the stack stands for; zero is a bare pin.
        ///   - added: how much of it is new.
        ///   - tallest: what a full pin stands for.
        ///   - plate: what one plate stands for.
        public init(
            id: Int, value: Double, added: Double, tallest: Double, plate: Double, number: String? = nil,
            showsNumber: Bool = true, name: String? = nil, note: String? = nil, dots: Int = 0
        ) {
            self.id = id
            let isBare = value <= 0 || tallest <= 0 || plate <= 0
            height = isBare ? 0 : min(value / tallest, 1)
            plates = isBare ? 0 : max(Int((value / plate).rounded()), 1)
            gold = isBare ? 0 : min(max(added / value, 0), 1)
            self.added = isBare || added <= 0 ? 0 : min(max(Int((added / plate).rounded()), 1), plates)
            self.number = number
            self.showsNumber = showsNumber
            self.name = name
            self.note = note
            self.dots = dots
        }
    }

    private let pins: [Pin]
    private let light: TrailLight
    private let touched: Pin.ID?

    /// How tall the pins stand, with room for a number over them.
    public nonisolated static let height: CGFloat = 200
    /// From the page's edge to the first pin.
    public nonisolated static let leading: CGFloat = 18

    /// - Parameter touched: the pin under a finger, which the others dim beside.
    public init(_ pins: [Pin], light: TrailLight, touched: Pin.ID? = nil) {
        self.pins = pins
        self.light = light
        self.touched = touched
    }

    /// How far across the page the pins go.
    public nonisolated static func reach(_ count: Int, width: CGFloat) -> CGFloat {
        LoadPinsShape(width: width, pins: count).reach
    }

    /// The ground left beside the pins for a lifter: its middle, and how large one fits.
    public nonisolated static func room(beside count: Int, width: CGFloat) -> (middle: CGFloat, figure: CGFloat) {
        let edge = leading + reach(count, width: width)
        return ((edge + width) / 2, min(width - edge - 8, 210))
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = LoadPinsShape(width: proxy.size.width, pins: pins.count)
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in
                        LoadPinsPainter(shape: shape, pins: pins, light: light, touched: touched, progress: progress)
                            .paint(in: context)
                    }
                }
                ForEach(Array(pins.enumerated()), id: \.element.id) { place, pin in
                    if let number = pin.number, touched.map({ $0 == pin.id }) ?? pin.showsNumber {
                        Text(verbatim: number)
                            .font(.topsetFootnote.weight(.bold)).monospacedDigit()
                            .fixedSize()
                            .position(x: shape.across(place), y: LoadPinsShape.number)
                    }
                }
            }
            .onSky(light)
            .inFixedShape()
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
    }

    /// The date under each pin, and its reps or a dot for each workout. One height, whatever is on it.
    public struct Names: View {
        private let pins: [Pin]
        private let light: TrailLight
        private let width: CGFloat
        private let touched: Pin.ID?

        private static let height: CGFloat = 54
        /// Dots under one another before a second line of them.
        private static let deep = 6

        public init(_ pins: [Pin], light: TrailLight, width: CGFloat, touched: Pin.ID? = nil) {
            self.pins = pins
            self.light = light
            self.width = width
            self.touched = touched
        }

        public var body: some View {
            let shape = LoadPinsShape(width: width, pins: pins.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in dots(shape, in: context) }
                ForEach(Array(pins.enumerated()), id: \.element.id) { place, pin in
                    let isQuiet = touched.map { $0 != pin.id } ?? false
                    VStack(spacing: 1) {
                        if let name = pin.name { Text(verbatim: name) }
                        if let note = pin.note { Text(verbatim: note) }
                    }
                    .frame(height: Self.height, alignment: .top)
                    .fixedSize()
                    .opacity(isQuiet ? 0.6 : 1)
                    .position(x: shape.across(place), y: Self.height / 2)
                }
            }
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(light.groundInk)
            .inFixedShape()
            .frame(width: width, height: Self.height)
            .accessibilityHidden(true)
        }

        private func dots(_ shape: LoadPinsShape, in context: GraphicsContext) {
            for (place, pin) in pins.enumerated() where pin.dots > 0 {
                let columns = (pin.dots - 1) / Self.deep + 1
                let apart = min(5, (shape.column - 3) / CGFloat(columns))
                let start = shape.across(place) - apart * CGFloat(columns - 1) / 2
                for dot in 0..<pin.dots {
                    let middle = CGPoint(
                        x: start + apart * CGFloat(dot / Self.deep), y: 23 + 5.4 * CGFloat(dot % Self.deep))
                    context.fill(
                        Path(ellipseIn: CGRect(center: middle, radius: 1.7)),
                        with: .color(.white.opacity(touched.map { $0 != pin.id } ?? false ? 0.5 : 0.95)))
                }
            }
        }
    }
}

/// Draws the pins and their plates.
private struct LoadPinsPainter {
    let shape: LoadPinsShape
    let pins: [LoadPins.Pin]
    let light: TrailLight
    let touched: LoadPins.Pin.ID?
    let progress: Double

    func paint(in context: GraphicsContext) {
        guard !pins.isEmpty else { return }
        let base = CGRect(x: LoadPins.leading - 6, y: LoadPins.height - 4, width: shape.reach + 12, height: 6)
        context.fill(Path(roundedRect: base, cornerRadius: 2.5), with: .color(light.line))
        for (place, pin) in pins.enumerated() {
            var own = context
            if let touched, touched != pin.id { own.opacity = 0.42 }
            stack(pin, at: place, in: own)
        }
    }

    private func stack(_ pin: LoadPins.Pin, at place: Int, in context: GraphicsContext) {
        let middle = shape.across(place)
        let half = min(shape.plate * 0.12, 2)
        let post = CGRect(
            x: middle - half, y: LoadPinsShape.top, width: half * 2,
            height: LoadPins.height - LoadPinsShape.top - 4)
        let steel = light.steel
        context.fill(
            Path(roundedRect: post, cornerRadius: half),
            with: .linearGradient(
                Gradient(colors: [steel.face, steel.bright, steel.dark]), startPoint: CGPoint(x: post.minX, y: 0),
                endPoint: CGPoint(x: post.maxX, y: 0)))
        let share = Turns.share(place, of: pins.count, at: progress)
        for (plate, slab) in shape.plates(pin).enumerated() {
            let on = Turns.share(plate, of: pin.plates, at: share)
            guard on > 0 else { continue }
            let rect = CGRect(
                x: middle - shape.plate / 2, y: slab.lowerBound - CGFloat(1 - on) * 30, width: shape.plate,
                height: slab.upperBound - slab.lowerBound)
            var placed = context
            placed.opacity *= on
            StackPainter.fill(
                Path(roundedRect: rect, cornerRadius: min(3.5, rect.height * 0.36)), in: rect,
                plate >= pin.plates - pin.added ? StackPainter.addedPlate : StackPainter.plate, in: placed)
        }
    }
}

#Preview {
    let loads = [155.0, 160, 160, 175, 180, 185, 190]
    LoadPins(
        loads.enumerated().map { place, load in
            LoadPins.Pin(
                id: place, value: load, added: place == 3 ? 15 : place == 5 ? 5 : 0, tallest: 190, plate: 10,
                number: load.formatted(), showsNumber: place == 0 || place == 6)
        }, light: .day
    )
    .frame(width: 402)
    .background(Color.cyan)
}
