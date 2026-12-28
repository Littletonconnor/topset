import SwiftUI

/// One number on a flip card, in its colours.
struct CardFace {
    let text: String
    let inks: CardInks
}

/// Draws one card of a flip board from its top left corner: the pack under it,
/// two halves on a hinge with a flap part way over, the rings it hangs from and the marks along its foot.
struct FlipPainter {
    let size: CGSize
    let unit: CGFloat
    let light: TrailLight

    private enum Half { case top, bottom }

    /// How far round the hinge a half is.
    private struct Swing {
        /// How much of its height shows.
        var open: Double = 1
        /// From the flap over it.
        var shade: Double = 0
    }

    /// - Parameters:
    ///   - faces: every number the card shows on its way, in order.
    ///   - progress: from 0, the first of them, to 1, the last.
    func card(_ faces: [CardFace], progress: Double, in context: GraphicsContext) {
        guard let last = faces.indices.last else { return }
        let turned = progress * Double(last)
        let place = min(last, Int(turned))
        let flap = turned - Double(place)
        let face = faces[place]
        pack(face.inks, in: context)
        guard flap > 0, place < last else {
            half(.top, face, in: context)
            half(.bottom, face, in: context)
            return fittings(in: context)
        }
        let next = faces[place + 1]
        half(.top, next, Swing(shade: 0.18 * (1 - flap)), in: context)
        half(.bottom, face, Swing(shade: 0.25 * max(0, flap - 0.5)), in: context)
        let stands = cos(flap * .pi)
        if flap < 0.5 {
            half(.top, face, Swing(open: stands, shade: flap * 0.5), in: context)
        } else {
            half(.bottom, next, Swing(open: -stands, shade: (1 - flap) * 0.45), in: context)
        }
        fittings(in: context)
    }

    private func half(_ half: Half, _ face: CardFace, _ swing: Swing = Swing(), in context: GraphicsContext) {
        let inks = face.inks
        let (middle, gap) = (size.height / 2, 0.7 * unit)
        var flap = context
        flap.translateBy(x: 0, y: middle)
        flap.scaleBy(x: 1, y: max(swing.open, 0.01))
        let rect = CGRect(
            x: 0, y: half == .top ? -middle : gap, width: size.width, height: middle - gap)
        let (round, square) = (10 * unit, 2 * unit)
        let (up, down) = half == .top ? (round, square) : (square, round)
        let outline = UnevenRoundedRectangle(
            topLeadingRadius: up, bottomLeadingRadius: down, bottomTrailingRadius: down, topTrailingRadius: up
        ).path(in: rect)
        flap.fill(
            outline, with: LandPainter.down(half == .top ? inks.top : inks.bottom, from: rect.minY, to: rect.maxY))
        flap.clip(to: outline)
        var letters = flap
        letters.translateBy(x: size.width / 2, y: 0)
        let tall: CGFloat = face.text.count > 3 ? 40 : face.text.count > 2 ? 48 : 58
        GearLetters(words: face.text, size: tall * unit, width: size.width * 0.86, ink: inks.ink).paint(in: letters)
        if half == .top {
            flap.fill(
                Path(CGRect(x: 8 * unit, y: rect.minY + 0.9 * unit, width: size.width - 16 * unit, height: unit)),
                with: .color(.white.opacity(0.55)))
        }
        if swing.shade > 0 { flap.fill(outline, with: .color(light.line.opacity(swing.shade))) }
    }

    /// The edges of the cards still under this one.
    private func pack(_ inks: CardInks, in context: GraphicsContext) {
        for depth in [4.2, 2.6, 1.3] as [CGFloat] {
            let edge = CGRect(
                x: depth * 0.5 * unit, y: size.height / 2, width: size.width - depth * unit,
                height: size.height / 2 + depth * unit)
            context.fill(
                Path(roundedRect: edge, cornerRadius: 10 * unit),
                with: .color((inks.bottom.last ?? .white).mix(with: light.line, by: 0.12 + depth * 0.06)))
        }
    }

    /// The hinge at each side and the rings through the card's two holes.
    private func fittings(in context: GraphicsContext) {
        for x in [0, size.width - 4 * unit] {
            context.fill(
                Path(
                    roundedRect: CGRect(x: x, y: size.height / 2 - 4 * unit, width: 4 * unit, height: 8 * unit),
                    cornerRadius: 1.4 * unit), with: .color(light.steel.dark))
        }
        for share in [0.22, 0.78] as [CGFloat] {
            let x = size.width * share
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: 4.6 * unit), radius: 2.6 * unit)),
                with: .color(light.line.opacity(0.55)))
            let ring = CGRect(x: x - 3 * unit, y: -15 * unit, width: 6 * unit, height: 20 * unit)
            context.fill(
                Path(roundedRect: ring, cornerRadius: 3 * unit),
                with: .linearGradient(
                    Gradient(colors: [light.steel.bright, .white, light.steel.dark]),
                    startPoint: CGPoint(x: ring.minX, y: 0), endPoint: CGPoint(x: ring.maxX, y: 0)))
        }
    }

    /// A mark along the foot for every tenth of what they are getting to.
    func marks(_ share: Double, mine: Bool, in context: GraphicsContext) {
        let gap = 2 * unit
        let wide = (size.width - gap * 9) / 10
        for index in 0..<10 {
            let mark = CGRect(
                x: CGFloat(index) * (wide + gap), y: size.height + 9 * unit, width: wide, height: 7 * unit)
            let shape = Path(roundedRect: mark, cornerRadius: 2 * unit)
            context.fill(shape, with: .color(.white.opacity(0.18)))
            let filled = min(1, max(0, share * 10 - Double(index)))
            guard filled > 0 else { continue }
            var lit = context
            lit.clip(to: Path(CGRect(x: mark.minX, y: mark.minY, width: wide * filled, height: mark.height)))
            let colors: [Color] =
                mine
                ? [TrailLight.color(0x7CC0FF), TrailLight.color(0x2E8BFA), TrailLight.color(0x0B5BD0)]
                : [.white, TrailLight.color(0xCFC9B8)]
            lit.fill(shape, with: LandPainter.down(colors, from: mark.minY, to: mark.maxY))
        }
    }
}
