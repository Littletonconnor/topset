import SwiftUI

/// A whole loaded bar from the front, plates edge on at both ends, each the
/// size and colour it has in the gym, so a few lifts compare at a glance. It
/// says nothing to VoiceOver: the weight beside it does.
public struct FrontBar: View {
    private let plates: [WeightPlate]
    private let settled: Int

    /// - Parameters:
    ///   - plates: what goes on each side, in any order.
    ///   - toGo: the plates still to add on each side, drawn as dashed outlines beyond them.
    public init(plates: [WeightPlate], toGo: [WeightPlate] = []) {
        let on = WeightPlate.fitting(plates)
        settled = on.count
        self.plates = on + Self.fitting(toGo, beyond: on)
    }

    public var body: some View {
        Canvas { context, size in
            let middle = CGPoint(x: size.width / 2, y: size.height / 2)
            let unit = size.width / Self.width
            steel(
                CGRect(x: 4 * unit, y: middle.y - 2.4 * unit, width: size.width - 8 * unit, height: 4.8 * unit),
                in: context)
            for side in [CGFloat(-1), 1] {
                let collar = CGRect(
                    x: middle.x + side * 31.75 * unit - 1.75 * unit, y: middle.y - 5.5 * unit, width: 3.5 * unit,
                    height: 11 * unit)
                context.fill(Path(collar), with: .color(TrailLight.color(0x8A909B)))
                for (place, frame) in Self.frames(plates, in: size).enumerated() {
                    let x = side > 0 ? middle.x + frame.minX : middle.x - frame.maxX
                    let rect = CGRect(x: x, y: frame.minY, width: frame.width, height: frame.height)
                    if place < settled {
                        draw(plates[place], in: rect, context)
                    } else {
                        outline(rect, context)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// The plates still to go on that the sleeve has room for.
    static func fitting(_ toGo: [WeightPlate], beyond on: [WeightPlate]) -> [WeightPlate] {
        var room = BarLayout.room - length(on)
        return toGo.sorted { $0.weight > $1.weight }.prefix { plate in
            room -= length([plate])
            return room >= 0
        }
    }

    private static func length(_ plates: [WeightPlate]) -> CGFloat {
        plates.reduce(0) { $0 + WeightPlate.sizes[$1.size].thickness }
    }

    /// The width everything on it is measured for; a narrower one is drawn smaller.
    static let width: CGFloat = 220
    /// Half the shaft, out to the collars' outside faces.
    private static let shaft: CGFloat = 33.5

    /// Each plate's place on the trailing side, measured across from the bar's middle.
    static func frames(_ plates: [WeightPlate], in size: CGSize) -> [CGRect] {
        // A full sleeve ends just inside the bar's end.
        let unit = size.width / width
        let scale = (width / 2 - shaft - 10) * unit / BarLayout.room
        var x = shaft * unit
        return plates.map { plate in
            let real = WeightPlate.sizes[plate.size]
            let width = real.thickness * scale
            let tall = size.height * 0.9 * real.radius / WeightPlate.sizes[0].radius
            defer { x += width }
            return CGRect(x: x, y: (size.height - tall) / 2, width: max(width - 0.9 * unit, 0.5), height: tall)
        }
    }

    private func steel(_ rect: CGRect, in context: GraphicsContext) {
        context.fill(
            Path(roundedRect: rect, cornerRadius: rect.height / 2),
            with: LandPainter.down(
                [0xF2F4F7, 0xAEB4BE, 0x6D7480].map(TrailLight.color), from: rect.minY, to: rect.maxY))
    }

    /// A plate still to go on.
    private func outline(_ rect: CGRect, _ context: GraphicsContext) {
        let shape = Path(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: min(2.4, rect.width * 0.35))
        context.fill(shape, with: .color(Palette.surface1))
        context.stroke(shape, with: .color(Palette.accent), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2]))
    }

    private func draw(_ plate: WeightPlate, in rect: CGRect, _ context: GraphicsContext) {
        let shape = Path(roundedRect: rect, cornerRadius: min(2.4, rect.width * 0.35))
        let fill = plate.color.fill
        context.fill(
            shape,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: fill.mix(with: .white, by: 0.18), location: 0),
                    .init(color: fill.mix(with: .white, by: 0.38), location: 0.22), .init(color: fill, location: 0.5),
                    .init(color: fill.mix(with: .black, by: 0.32), location: 1),
                ]), startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
        // White and black plates would be lost on a card without an edge.
        context.stroke(shape, with: .color(Palette.ink3), lineWidth: 0.4)
    }
}

#Preview {
    VStack {
        FrontBar(plates: [45, 45, 45, 25].map { WeightPlate($0, metric: false) })
        FrontBar(plates: [45, 45, 10, 5].map { WeightPlate($0, metric: false) })
        FrontBar(
            plates: [45, 45, 10].map { WeightPlate($0, metric: false) }, toGo: [WeightPlate(10, metric: false)])
        FrontBar(plates: [])
    }
    .frame(width: 220, height: 140)
    .padding()
}
