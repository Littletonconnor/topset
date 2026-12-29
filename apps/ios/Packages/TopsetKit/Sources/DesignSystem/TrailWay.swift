import SwiftUI

/// What stands along a trail besides the people on it: where a part of it
/// starts, how far a relay has come and the flag it is going to.
public struct TrailWay: Equatable, Sendable {
    /// Places on the path, in metres, each under a small plate: a head start, or where one leg ends and the next begins.
    public var marks: [Double]
    /// Beside the first of them: "Maya started here".
    public var note: String?
    /// The flag; nil for a trail that goes on.
    public var finish: Double?
    /// How far the path has been walked, when that isn't where the furthest person stands.
    public var reached: Double?
    /// Where the lifter's own stretch begins.
    public var mineFrom: Double
    /// Whoever is at `reached` carries the baton.
    public var hasBaton: Bool
    /// A small plate on the path every so many metres walked; nil for none.
    public var every: Double?
    /// The furthest anyone will get, so the trail stays still while they set off; nil for where they are.
    public var most: Double?

    /// Where the small plates are, as far as anyone has been.
    func plates(upTo furthest: Double) -> [Double] {
        guard let every, every > 0 else { return [] }
        // A long trail keeps its plates apart.
        let step = every * max(1, ((most ?? furthest) / every / 8).rounded(.up))
        return Array(stride(from: step, through: furthest, by: step))
    }

    /// Where the dots ahead of `furthest` stop: at the flag, or nil when they run on, with no flag or with it passed.
    func dotsEnd(past furthest: Double) -> Double? { finish.flatMap { furthest > $0 ? nil : $0 } }

    public init(
        marks: [Double] = [], note: String? = nil, finish: Double? = nil, reached: Double? = nil, mineFrom: Double = 0,
        hasBaton: Bool = false, every: Double? = nil, most: Double? = nil
    ) {
        self.marks = marks
        self.note = note
        self.finish = finish
        self.reached = reached
        self.mineFrom = mineFrom
        self.hasBaton = hasBaton
        self.every = every
        self.most = most
    }
}

/// A small plate lying on the path.
struct WayMark {
    let light: TrailLight

    /// - Parameter flat: how much shorter than wide it is, for one seen lying down.
    func paint(at point: CGPoint, radius: CGFloat, flat: CGFloat = 0.5, in context: GraphicsContext) {
        let rings: [(CGFloat, Color)] = [
            (1.25, light.shadow.opacity(0.35)), (1.12, .white), (0.84, light.plate.face), (0.3, light.plate.hub),
        ]
        for (share, color) in rings {
            let (across, down) = (radius * share, radius * share * flat)
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        x: point.x - across, y: point.y - down, width: across * 2, height: down * 2)),
                with: .color(color))
        }
    }
}

/// A flag on its pole, waving, in the red of a 25 kg plate unless it has a colour of its own.
struct FlagPainter {
    let height: CGFloat
    let light: TrailLight
    var cloth = PlateColor.red.fill

    /// - Parameter foot: where the pole stands.
    func paint(at foot: CGPoint, in context: GraphicsContext) {
        var pole = Path()
        pole.move(to: foot)
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - height))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: height * 0.07, lineCap: .round))
        func place(_ across: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: foot.x + height * across, y: foot.y - height + height * down)
        }
        let sheet = Path { path in
            path.move(to: place(0, 0))
            path.addCurve(to: place(0.5, 0.02), control1: place(0.17, -0.07), control2: place(0.29, 0.08))
            path.addLine(to: place(0.5, 0.31))
            path.addCurve(to: place(0, 0.31), control1: place(0.29, 0.37), control2: place(0.17, 0.23))
            path.closeSubpath()
        }
        context.fill(
            sheet,
            with: .linearGradient(
                Gradient(colors: [cloth, cloth.mix(with: light.shadow, by: 0.18), cloth]), startPoint: place(0, 0),
                endPoint: place(0.5, 0)))
    }
}

/// A relay's baton: red with a white band near each end.
struct BatonMark: View {
    let length: CGFloat

    var body: some View {
        let red = PlateColor.red.fill
        Capsule()
            .fill(
                LinearGradient(
                    colors: [red.mix(with: .white, by: 0.3), red, red.mix(with: .black, by: 0.25)], startPoint: .top,
                    endPoint: .bottom)
            )
            .overlay {
                HStack {
                    Rectangle().frame(width: length * 0.1)
                    Spacer()
                    Rectangle().frame(width: length * 0.1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, length * 0.2)
            }
            .clipShape(Capsule())
            .frame(width: length, height: length * 0.26)
            .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
            .rotationEffect(.degrees(-40))
    }
}
