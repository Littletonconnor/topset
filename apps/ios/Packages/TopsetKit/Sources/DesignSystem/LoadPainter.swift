import SwiftUI

/// Draws a loaded pin from pictures of its parts: the base, the pin, and each
/// plate as its colour's light and shade with what the rubber reflects on top.
struct LoadPainter {
    let layout: PinLayout

    /// Where the middle of each picture is, in its own pixels, one to a millimetre.
    private static let scaleBase = CGPoint(x: 239, y: 171)
    private static let setsBase = CGPoint(x: 184, y: 73)
    private static let rod = CGPoint(x: 24, y: 535)
    /// How far a plate falls, as a share of the picture's height.
    private static let drop: CGFloat = 0.5
    private static let lift: CGFloat = 0.32
    /// How much shorter than wide a circle lying flat is.
    private static let tilt: CGFloat = 0.174

    func paintResting(_ plates: [PinPlate], label: String?, in context: GraphicsContext) {
        picture(
            layout.hasLabel ? "pin-scale" : "pin-base", at: layout.foot,
            anchor: layout.hasLabel ? Self.scaleBase : Self.setsBase, in: context)
        if let label {
            let front = 235 * Self.tilt - 55 * 0.985
            write(
                GearLetters(words: label, size: 62, width: 170),
                at: CGPoint(x: layout.foot.x, y: layout.foot.y + front * layout.scale), in: context)
        }
        rod(in: context)
        for (place, plate) in plates.enumerated() {
            draw(plate, at: layout.point(layout.middle(of: place, plates)), in: context)
        }
        if let last = plates.last {
            rod(above: layout.point(layout.middle(of: plates.count - 1, plates) + last.thickness / 2).y, in: context)
        }
    }

    /// The plates coming off, and the one on its way down.
    func paintMoving(
        _ change: LoadChange, from old: [PinPlate], to new: [PinPlate], in context: GraphicsContext
    ) {
        if change.gone < 1 {
            var leaving = context
            leaving.opacity = 1 - change.gone
            for place in old.indices.dropFirst(change.kept) {
                paint(old, place, up: CGFloat(change.gone) * Self.lift, in: leaving)
            }
        } else if let falling = change.falling {
            var arriving = context
            arriving.opacity = min(1, falling * 6)
            paint(new, change.settled, up: LoadChange.height(falling: falling) * Self.drop, in: arriving)
        }
    }

    /// One plate `up` over its place, on the pin.
    private func paint(_ plates: [PinPlate], _ place: Int, up: CGFloat, in context: GraphicsContext) {
        var point = layout.point(layout.middle(of: place, Array(plates.prefix(place + 1))))
        point.y -= up * layout.size.height
        draw(plates[place], at: point, in: context)
        rod(above: point.y - plates[place].thickness / 2 * 0.985 * layout.scale, in: context)
    }

    private func draw(_ plate: PinPlate, at point: CGPoint, in context: GraphicsContext) {
        var rubber = context
        rubber.addFilter(.colorMultiply(plate.color.fill))
        picture("\(plate.picture)-shade", at: point, in: rubber)
        var shine = context
        shine.blendMode = .plusLighter
        picture("\(plate.picture)-shine", at: point, in: shine)
        if plate.gold { picture("\(plate.picture)-gold", at: point, in: context) }
        guard let letters = plate.letters, plate.thickness >= 60 else { return }
        write(
            GearLetters(words: letters, size: plate.thickness * 0.7, width: plate.radius * 1.3, ink: plate.color.ink),
            at: CGPoint(x: point.x, y: point.y + plate.radius * Self.tilt * 0.94 * layout.scale), in: context)
    }

    /// The pin, or the part of it over what it goes through.
    private func rod(above top: CGFloat? = nil, in context: GraphicsContext) {
        var clear = context
        if let top {
            let height = layout.size.height
            clear.clip(to: Path(CGRect(x: 0, y: -height, width: layout.size.width, height: height + top)))
        }
        picture("pin-rod", at: layout.point(layout.base), anchor: Self.rod, in: clear)
    }

    private func picture(
        _ name: String, at point: CGPoint, anchor: CGPoint? = nil, in context: GraphicsContext
    ) {
        let image = context.resolve(Image("gear-\(name)", bundle: .module).interpolation(.high))
        let middle = anchor ?? CGPoint(x: image.size.width / 2, y: image.size.height / 2)
        context.draw(
            image,
            in: CGRect(
                x: point.x - middle.x * layout.scale, y: point.y - middle.y * layout.scale,
                width: image.size.width * layout.scale, height: image.size.height * layout.scale))
    }

    private func write(_ letters: GearLetters, at point: CGPoint, in context: GraphicsContext) {
        var placed = context
        placed.translateBy(x: point.x, y: point.y)
        placed.scaleBy(x: layout.scale, y: layout.scale)
        letters.paint(in: placed)
    }
}
