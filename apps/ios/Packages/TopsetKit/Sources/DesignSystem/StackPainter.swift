import SwiftUI

/// Draws the sky with its plate, the far mountains, and a block's weeks as
/// stacks of plates standing on the ground.
struct StackPainter {
    let shape: StackShape
    /// The workouts finished in each week.
    let done: [Int]
    let easy: Set<Int>
    /// The block hasn't started: every plate to come shows faintly.
    let isAhead: Bool
    /// Stacks still to come, whose plates show faintly.
    var ahead: Set<Int> = []
    /// Words stand over the stacks: each pin ends at its own plates, and the sun sits low at the right,
    /// so neither is behind a word.
    var hasWords = false
    /// Plates at the top of a stack that weren't there before, by stack: gold, as any new best is.
    var added: [Int: Int] = [:]
    /// Plates taken off the top of a stack, by stack: they lift away and leave the pin bare.
    var gone: [Int: Int] = [:]
    /// A word or a figure stands over each stack, so the sky and its plate are the ones words read on.
    var hasLabels = false
    let light: TrailLight
    /// The plates each stack had before the ones now landing, and how far those are: 1 once all of them rest.
    var before: [Int] = []
    var landing = 1.0
    /// Plates that swing over to their stack from another day's.
    var carry: StackCarry?

    private var size: CGSize { shape.size }

    private static let mountains = [
        Peak(0.05, 0.56, 0.35, 0.4), Peak(0.36, 0.66, 0.4, 0.4), Peak(0.98, 0.56, 0.35, 0.4),
    ]
    /// A finished workout, round and lit from the left: the blue that marks the lifter's own everywhere.
    static let plate = Gradient(stops: [
        .init(color: TrailLight.color(0x1668D6), location: 0), .init(color: TrailLight.color(0x2E8BFA), location: 0.1),
        .init(color: TrailLight.color(0x6DB5FF), location: 0.32),
        .init(color: TrailLight.color(0x1F80F5), location: 0.6),
        .init(color: TrailLight.color(0x0B50B4), location: 1),
    ])
    /// A plate added since: the same light on gold.
    static let addedPlate = Gradient(stops: [
        .init(color: TrailLight.color(0xC98A08), location: 0), .init(color: TrailLight.color(0xF2B300), location: 0.1),
        .init(color: TrailLight.color(0xFFE07A), location: 0.32),
        .init(color: TrailLight.color(0xF0B000), location: 0.6),
        .init(color: TrailLight.color(0xA86F00), location: 1),
    ])
    /// The light on a plate's top edge and the shade under its bottom one.
    private static let edges = Gradient(stops: [
        .init(color: .white.opacity(0.45), location: 0), .init(color: .white.opacity(0.12), location: 0.14),
        .init(color: .white.opacity(0), location: 0.3),
        .init(color: TrailLight.color(0x04204F).opacity(0), location: 0.72),
        .init(color: TrailLight.color(0x04204F).opacity(0.38), location: 1),
    ])

    /// Rises as the block fills, and stays under the words.
    private var sun: CGRect {
        if hasWords {
            let radius = size.height * 0.17
            return CGRect(
                x: size.width * 0.9 - radius, y: size.height * 0.7 - radius, width: radius * 2, height: radius * 2)
        }
        let all = CGFloat(max(shape.weeks * shape.planned, 1))
        let (was, now) = (CGFloat(before.reduce(0, +)), CGFloat(done.reduce(0, +)))
        let filled = min((landing < 1 ? was + (now - was) * landing : now) / all, 1)
        let radius = size.height * 0.28
        return CGRect(
            x: size.width * 0.76 - radius, y: size.height * (0.66 - 0.08 * filled) - radius, width: radius * 2,
            height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun, plate: hasLabels ? light.wordPlate : nil)
        painter.sky(bands: hasLabels ? light.wordSky : nil, in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: shape.ground + 4), in: context)
        painter.haze(foot: shape.ground, height: size.height * 0.3, opacity: 0.5, in: context)
        let line = { (x: CGFloat) in shape.ground + 1.5 * sin(x / max(size.width, 1) * 6) }
        painter.ground(under: line, from: shape.ground, in: context)
        for week in 1...max(done.count, 1) { stack(week, in: context) }
        painter.grain(in: context)
    }

    private func stack(_ week: Int, in context: GraphicsContext) {
        let middle = shape.across(week)
        let count = min(done.indices.contains(week - 1) ? done[week - 1] : 0, shape.planned)
        let isFull = count >= shape.planned
        let standing = count + (gone[week] ?? 0)
        if hasWords && standing == 0 { return }
        let top = hasWords ? shape.pinTop(over: standing) : shape.top
        let wide = shape.plate.width
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - wide * 0.3, y: shape.ground - 3, width: wide * 0.6, height: 4),
                cornerRadius: 2), with: .color(light.line))
        // A pin holding all its plates catches the light.
        let steel = light.steel
        let inks = [
            steel.face.mix(with: light.line, by: 0.25), steel.bright, steel.dark.mix(with: light.line, by: 0.2),
        ]
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - 2, y: top, width: 4, height: shape.ground - top),
                cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: isFull ? inks : inks.map { $0.mix(with: light.line, by: 0.4) }),
                startPoint: CGPoint(x: middle - 2, y: 0), endPoint: CGPoint(x: middle + 2, y: 0)))
        for place in 0..<(isAhead ? shape.planned : count) {
            guard let away = away(week: week, place: place, of: count) else { continue }
            plate(
                shape.plate(week: week, place: place, easy: easy.contains(week)).offsetBy(dx: away.x, dy: away.y),
                isFaint: isAhead || ahead.contains(week),
                isAdded: place >= count - (added[week] ?? 0), in: context)
        }
        // Carried plates are on their way already; any others go straight up and out of sight.
        guard carry == nil, landing < 1 else { return }
        for place in count..<standing {
            let share = Turns.share(standing - 1 - place, of: standing - count, at: landing)
            var leaving = context
            leaving.opacity = 1 - share
            plate(
                shape.plate(week: week, place: place, easy: easy.contains(week))
                    .offsetBy(dx: 0, dy: -share * shape.plate.height * 3),
                isFaint: ahead.contains(week), isAdded: false, in: leaving)
        }
    }

    /// How far a plate still is from its place; nil while it is out of sight.
    private func away(week: Int, place: Int, of count: Int) -> CGPoint? {
        if let from = carry?.start(of: week) {
            return StackCarry.away(
                across: shape.across(from) - shape.across(week), rise: shape.plate.height * 3.4,
                share: Turns.share(count - 1 - place, of: count, at: landing))
        }
        let over = StackLanding(before: before, done: done, progress: landing).height(week: week, place: place)
        return over < 1 ? CGPoint(x: 0, y: -over * (shape.ground - shape.top)) : nil
    }

    /// A plate on its side, with light along its top edge and shade along its bottom one.
    private func plate(_ rect: CGRect, isFaint: Bool, isAdded: Bool, in context: GraphicsContext) {
        let outline = Path(roundedRect: rect, cornerRadius: min(4.5, rect.height * 0.36))
        guard !isFaint else {
            context.fill(outline, with: .color(light.rim.opacity(0.45)))
            return
        }
        Self.fill(outline, in: rect, isAdded ? Self.addedPlate : Self.plate, in: context)
    }

    /// The light on a plate lying flat.
    static func fill(_ outline: Path, in rect: CGRect, _ inks: Gradient = Self.plate, in context: GraphicsContext) {
        context.fill(
            outline,
            with: .linearGradient(
                inks, startPoint: CGPoint(x: rect.minX, y: rect.midY), endPoint: CGPoint(x: rect.maxX, y: rect.midY)))
        context.fill(
            outline,
            with: .linearGradient(
                edges, startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
    }
}
