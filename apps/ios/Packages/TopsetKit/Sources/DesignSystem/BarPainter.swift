import SwiftUI

/// Draws a bar back to front: shaft and sleeve, each plate from the collar
/// out, then the sleeve again where it comes through the last plate.
struct BarPainter {
    let layout: BarLayout
    let plates: [BarPlate]
    var clipped = false

    /// The bar with `settled` plates on. With another arriving, that one is
    /// the front of the bar, and `paintArriving` draws it.
    func paintResting(_ settled: Int, isLoading: Bool, in context: GraphicsContext) {
        if settled > 0 { shadow(under: settled, in: context) }
        bar(in: context)
        for (place, plate) in plates.prefix(settled).enumerated() {
            draw(plate, at: middle(of: place), in: context)
            // A smaller plate outside it leaves its rim in sight, and the letters on it.
            if place < settled - 1 || isLoading, isInSight(place) {
                letter(plate, on: face(of: place + 1), in: context)
            }
        }
        guard !isLoading, settled > 0 else { return }
        front(plates[settled - 1], on: face(of: settled), full: clipped && settled == plates.count, in: context)
    }

    /// The plate for this place, `sliding` of the way on from the end of the sleeve.
    func paintArriving(_ place: Int, sliding: Double, in context: GraphicsContext) {
        var arriving = context
        arriving.opacity = min(1, sliding * 3)
        let away = CGFloat(1 - sliding) * 150
        draw(plates[place], at: middle(of: place) + away, in: arriving)
        front(plates[place], on: face(of: place + 1) + away, full: false, in: context)
    }

    /// What is in front of the outermost plate: its letters, and the sleeve through it.
    private func front(_ plate: BarPlate, on face: CGFloat, full: Bool, in context: GraphicsContext) {
        letter(plate, on: face, in: context)
        if !full {
            var shaded = context
            shaded.clip(to: disc(plate.radius - 5, on: face))
            picture("cast", at: face, anchor: UnitPoint(x: 136 / 144, y: 12 / 272), in: shaded)
        }
        var near = context
        near.clip(to: sleeve(from: face))
        bar(in: near)
        if full { picture("collar", at: face + 17, anchor: UnitPoint(x: 62 / 132, y: 100 / 180), in: context) }
    }

    /// The middle of the plate in this place, 0 against the collar.
    private func middle(of place: Int) -> CGFloat { face(of: place) + plates[place].thickness / 2 }

    /// The outside face of the first `count` plates.
    private func face(of count: Int) -> CGFloat { 1 + plates.prefix(count).reduce(0) { $0 + $1.thickness } }

    /// Whether the plate outside this one is smaller.
    private func isInSight(_ place: Int) -> Bool {
        place + 1 < plates.count && plates[place + 1].radius < plates[place].radius
    }

    private func disc(_ radius: CGFloat, on face: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            .applying(layout.faceTransform(at: face))
    }

    private func bar(in context: GraphicsContext) {
        picture("bar", at: 0, anchor: UnitPoint(x: 640 / 2700, y: 235 / 343), in: context)
    }

    /// The rubber's light and shade in the plate's colour, then what it
    /// reflects on top, then the gold band.
    private func draw(_ plate: BarPlate, at millimetres: CGFloat, in context: GraphicsContext) {
        let name = plate.picture
        var rubber = context
        rubber.addFilter(.colorMultiply(plate.color.fill))
        picture("\(name)-shade", at: millimetres, in: rubber)
        var shine = context
        shine.blendMode = .plusLighter
        picture("\(name)-shine", at: millimetres, in: shine)
        if plate.gold { picture("\(name)-gold", at: millimetres, in: context) }
    }

    private func picture(
        _ name: String, at millimetres: CGFloat, anchor: UnitPoint = .center, in context: GraphicsContext
    ) {
        let image = context.resolve(Image("barbell-\(name)", bundle: .module).interpolation(.high))
        let unit = layout.scale / BarLayout.pixelsPerMillimetre
        let width = image.size.width * unit
        let height = image.size.height * unit
        let point = layout.point(millimetres)
        context.draw(
            image,
            in: CGRect(x: point.x - anchor.x * width, y: point.y - anchor.y * height, width: width, height: height))
    }

    /// The part of the sleeve in front of a plate's outside face.
    private func sleeve(from face: CGFloat) -> Path {
        let bore = disc(25, on: face)
        let along = Path { path in
            path.move(to: layout.point(face))
            path.addLine(to: layout.point(BarLayout.sleeveEnd + 60))
        }
        return bore.union(along.strokedPath(StrokeStyle(lineWidth: 50 * layout.scale)))
    }

    /// Full-size plates stand on the floor. A bar with smaller ones is in the rack.
    private func shadow(under count: Int, in context: GraphicsContext) {
        guard plates[0].radius == BarPlate.fullSize else { return }
        let near = layout.point(face(of: plates.prefix(count).count { $0.radius == BarPlate.fullSize }))
        let far = layout.point(0)
        let reach = 80 * layout.scale
        let bottom = near.y + 222 * layout.scale
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 9 * layout.scale))
            layer.fill(
                Path(
                    ellipseIn: CGRect(
                        x: near.x - reach, y: bottom - 12 * layout.scale, width: far.x - near.x + 2 * reach,
                        height: 22 * layout.scale)), with: .color(.black.opacity(0.28)))
        }
    }

    /// The owner's name or the plate's weight over the top of the face, and Topset's name under it.
    private func letter(_ plate: BarPlate, on face: CGFloat, in context: GraphicsContext) {
        var flat = context
        flat.concatenate(layout.faceTransform(at: face))
        flat.opacity *= 0.92
        let ring = LetterRing(radius: plate.letterRadius, ink: plate.color.ink)
        ring.set(plate.letters, size: plate.letterSize, in: flat)
        guard plate.radius == BarPlate.fullSize else { return }
        flat.rotate(by: .degrees(180))
        ring.set("TOPSET", size: 24, in: flat)
    }
}

/// Letters set round a circle, centred at its top.
private struct LetterRing {
    let radius: CGFloat
    let ink: Color

    func set(_ letters: String, size: CGFloat, in context: GraphicsContext) {
        let drawn = letters.map { letter in
            context.resolve(
                Text(verbatim: String(letter)).font(.system(size: size, weight: .bold)).foregroundStyle(ink))
        }
        let widths = drawn.map { $0.measure(in: CGSize(width: 200, height: 200)).width + size * 0.12 }
        var angle: CGFloat = -widths.reduce(0, +) / 2 / radius
        for (letter, width) in zip(drawn, widths) {
            angle += width / 2 / radius
            var turned = context
            turned.rotate(by: .radians(Double(angle)))
            turned.draw(letter, at: CGPoint(x: 0, y: -radius))
            angle += width / 2 / radius
        }
    }
}
