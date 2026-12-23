import SwiftUI
import UIKit

/// The bar friends load together: a real barbell seen from its end, with a
/// plate for each workout done. The newest plate faces you with its owner's
/// name, a gold band marks a new best, bare steel is what is left, and the
/// clip goes on once every workout is done. A plate that arrives while the
/// bar is on screen slides down the sleeve.
///
/// It draws rendered pictures of each part rather than a 3D scene, so it
/// costs one still image and scrolls like one. It says nothing to VoiceOver:
/// the words beside it do.
public struct LoadedBar: View {
    public struct Plate: Equatable, Sendable {
        let color: PlateColor
        /// Lettered round the plate in capitals, as a plate's maker is.
        let letters: String
        /// Set a new best in that workout.
        let gold: Bool

        public init(color: PlateColor, name: String, gold: Bool = false) {
            self.color = color
            letters = String(name.uppercased().prefix(10))
            self.gold = gold
        }
    }

    private let plates: [Plate]
    private let planned: Int
    private let leading: CGFloat
    /// Plates on the bar, with a part of one while it slides on.
    @State private var loaded: Double

    /// - Parameters:
    ///   - plates: oldest first, one for each workout done.
    ///   - planned: how many workouts fill the bar.
    ///   - leading: where the bar's near end starts, leaving room for words before it.
    public init(plates: [Plate], planned: Int, leading: CGFloat = 0) {
        let planned = max(planned, plates.count)
        let drawn = BarLayout.drawn(done: plates.count, planned: planned)
        self.plates = plates.suffix(drawn)
        self.planned = planned
        self.leading = leading
        _loaded = State(initialValue: Double(drawn))
    }

    /// Whether the bundle holds the picture of a part, which its test asks.
    static func hasPicture(_ name: String) -> Bool { UIImage(named: "barbell-\(name)", in: .module, with: nil) != nil }

    public var body: some View {
        BarDrawing(
            plates: plates, slots: min(max(planned, 1), BarLayout.mostPlates), leading: leading, loaded: loaded
        )
        .onChange(of: plates.count) { old, new in
            if new > old {
                Motion.animate(.layout) { loaded = Double(new) }
            } else {
                loaded = Double(new)
            }
        }
        .cue(trigger: plates.count) { old, new in new > old ? .setLogged : nil }
        .accessibilityHidden(true)
    }
}

/// The bar with `loaded` plates on, so the last one can be part of the way.
private struct BarDrawing: View, Animatable {
    let plates: [LoadedBar.Plate]
    let slots: Int
    let leading: CGFloat
    var loaded: Double

    var animatableData: Double {
        get { loaded }
        set { loaded = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let layout = BarLayout(size: size, leading: leading, slots: slots)
            BarPainter(layout: layout, plates: plates, loaded: loaded).paint(in: context)
        }
    }
}

/// Draws a bar back to front: shaft and sleeve, each plate from the collar
/// out, then the sleeve again where it comes through the last plate.
private struct BarPainter {
    let layout: BarLayout
    let plates: [LoadedBar.Plate]
    let loaded: Double

    func paint(in context: GraphicsContext) {
        let settled = min(Int(loaded), plates.count)
        let sliding = settled < plates.count ? loaded - Double(settled) : 0
        if settled > 0 { shadow(under: settled, in: context) }
        bar(in: context)
        for (place, plate) in plates.prefix(settled).enumerated() {
            draw(plate, at: layout.middle(of: place), in: context)
        }
        var face = layout.face(of: settled)
        var front = settled > 0 ? plates[settled - 1] : nil
        if sliding > 0 {
            var arriving = context
            arriving.opacity = min(1, sliding * 3)
            let away = CGFloat(1 - sliding) * 150
            draw(plates[settled], at: layout.middle(of: settled) + away, in: arriving)
            face = layout.face(of: settled + 1) + away
            front = plates[settled]
        }
        guard let front else { return }
        let full = settled == layout.slots
        letter(front, on: face, in: context)
        if !full { picture("cast", at: face, anchor: UnitPoint(x: 136 / 144, y: 12 / 272), in: context) }
        var near = context
        near.clip(to: sleeve(from: face))
        bar(in: near)
        if full { picture("collar", at: face + 17, anchor: UnitPoint(x: 62 / 132, y: 100 / 180), in: context) }
    }

    private func bar(in context: GraphicsContext) {
        picture("bar", at: 0, anchor: UnitPoint(x: 640 / 2700, y: 235 / 343), in: context)
    }

    /// The rubber's light and shade in the plate's colour, then what it
    /// reflects on top, then the gold band.
    private func draw(_ plate: LoadedBar.Plate, at millimetres: CGFloat, in context: GraphicsContext) {
        let name = "plate-\(layout.thickness)"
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
        let bore = Path(ellipseIn: CGRect(x: -25, y: -25, width: 50, height: 50))
            .applying(layout.faceTransform(at: face))
        let along = Path { path in
            path.move(to: layout.point(face))
            path.addLine(to: layout.point(BarLayout.sleeveEnd + 60))
        }
        return bore.union(along.strokedPath(StrokeStyle(lineWidth: 50 * layout.scale)))
    }

    private func shadow(under count: Int, in context: GraphicsContext) {
        let near = layout.point(layout.face(of: count))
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

    /// The owner's name over the top of the face, and Topset's under it.
    private func letter(_ plate: LoadedBar.Plate, on face: CGFloat, in context: GraphicsContext) {
        var flat = context
        flat.concatenate(layout.faceTransform(at: face))
        flat.opacity *= 0.92
        round(plate.letters, size: 38, ink: plate.color.ink, in: flat)
        flat.rotate(by: .degrees(180))
        round("TOPSET", size: 24, ink: plate.color.ink, in: flat)
    }

    /// Sets letters round a circle, centred at its top.
    private func round(_ letters: String, size: CGFloat, ink: Color, in context: GraphicsContext) {
        let radius: CGFloat = 122
        let set = letters.map { letter in
            context.resolve(
                Text(verbatim: String(letter)).font(.system(size: size, weight: .bold)).foregroundStyle(ink))
        }
        let widths = set.map { $0.measure(in: CGSize(width: 200, height: 200)).width + size * 0.12 }
        var angle: CGFloat = -widths.reduce(0, +) / 2 / radius
        for (letter, width) in zip(set, widths) {
            angle += width / 2 / radius
            var turned = context
            turned.rotate(by: .radians(Double(angle)))
            turned.draw(letter, at: CGPoint(x: 0, y: -radius))
            angle += width / 2 / radius
        }
    }
}

#Preview {
    VStack(spacing: Space.s5) {
        LoadedBar(plates: [], planned: 14, leading: 40).frame(height: 160)
        LoadedBar(
            plates: [
                .init(color: .blue, name: "Sam"), .init(color: .red, name: "Riley", gold: true),
                .init(color: .yellow, name: "Maya"), .init(color: .green, name: "Jo"),
            ], planned: 9, leading: 40
        ).frame(height: 160)
        LoadedBar(
            plates: [.init(color: .blue, name: "Sam"), .init(color: .red, name: "Riley")], planned: 2, leading: 40
        )
        .frame(height: 160)
    }
    .background(Palette.surface1)
}
