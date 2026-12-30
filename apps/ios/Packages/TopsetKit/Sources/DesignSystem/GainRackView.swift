import SwiftUI

/// Draws a `GainRack`. A tap on a plate or its name opens the lift.
struct GainRackView: View {
    let rack: GainRack
    let light: TrailLight
    var onOpen: ((String) -> Void)?

    var body: some View {
        GeometryReader { proxy in
            let shape = GainRackShape(width: proxy.size.width, count: rack.plates.count)
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in paint(shape, at: progress, in: context) }
                }
                .accessibilityHidden(true)
                ForEach(Array(rack.plates.enumerated()), id: \.element.id) { index, plate in
                    let place = shape.place(index)
                    Button {
                        onOpen?(plate.id)
                    } label: {
                        name(plate)
                            .frame(width: place.column, height: shape.step, alignment: .bottom)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: plate.spoken))
                    .offset(
                        x: place.across - place.column / 2,
                        y: shape.top(place.shelf) + GainRackShape.front + 3 - shape.step)
                }
            }
            .frame(height: shape.height)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: rack.height)
        // Words on steel; the rows under it say the same at the largest text.
        .inFixedShape()
    }

    private func name(_ plate: GainRack.Plate) -> some View {
        let lines = Self.lines(plate.name)
        return VStack(spacing: 0) {
            Text(verbatim: lines.first)
            if let second = lines.second { Text(verbatim: second) }
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.white)
        // For a word longer than its shelf has room for, such as one a lifter made up.
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 2)
        .frame(height: GainRackShape.front)
    }

    /// A name on two lines, broken between words where the longer line is shortest; one word is one line.
    nonisolated static func lines(_ name: String) -> (first: String, second: String?) {
        let words = name.split(separator: " ")
        guard words.count > 1 else { return (name, nil) }
        let splits = (1..<words.count).map {
            (first: words[..<$0].joined(separator: " "), second: words[$0...].joined(separator: " "))
        }
        let best = splits.min { max($0.first.count, $0.second.count) < max($1.first.count, $1.second.count) }
        return best.map { ($0.first, $0.second) } ?? (name, nil)
    }

    private func paint(_ shape: GainRackShape, at progress: Double, in context: GraphicsContext) {
        guard !rack.plates.isEmpty else { return }
        let frame = RackFrame(width: shape.width, height: shape.height, light: light)
        frame.posts(in: context)
        for shelf in shape.shelves.indices {
            frame.shelf(at: shape.top(shelf), front: GainRackShape.front, in: context)
        }
        for (index, plate) in rack.plates.enumerated() {
            let on = Turns.share(index, of: rack.plates.count, at: progress)
            guard on > 0 else { continue }
            let place = shape.place(index)
            var placed = context
            placed.opacity = on
            placed.translateBy(
                x: place.across, y: shape.top(place.shelf) - shape.radius * 1.04 - 1 - CGFloat(1 - on) * 14)
            StampedPlate(plate: plate, light: light).paint(radius: shape.radius, in: placed)
        }
    }
}

/// Draws a plate from the front with its figure stamped over the hole and its unit under it.
struct StampedPlate {
    let plate: GainRack.Plate
    let light: TrailLight

    func paint(radius: CGFloat, in context: GraphicsContext) {
        func disc(_ share: CGFloat) -> Path {
            Path(ellipseIn: CGRect(center: .zero, radius: radius * share))
        }
        func lit(_ colors: [Color]) -> GraphicsContext.Shading {
            .linearGradient(
                Gradient(colors: colors), startPoint: CGPoint(x: -radius * 0.7, y: -radius * 0.7),
                endPoint: CGPoint(x: radius * 0.7, y: radius * 0.7))
        }
        let color = plate.isGain ? Palette.recordShape : PlateColor.blue.fill
        let ink = plate.isGain ? TrailLight.color(0x2B1D00) : Color.white
        context.fill(disc(1.04), with: .color(light.line.opacity(0.8)))
        context.fill(disc(1), with: lit([color.mix(with: .white, by: 0.5), color, color.mix(with: .black, by: 0.18)]))
        // Even behind the words, so they read the same all over it.
        context.fill(disc(0.9), with: lit([color.mix(with: .white, by: plate.isGain ? 0.2 : 0), color]))
        context.stroke(disc(0.9), with: .color(.white.opacity(0.5)), lineWidth: radius * 0.03)
        context.fill(disc(0.17), with: lit([.white, light.steel.bright, light.steel.face]))
        context.fill(disc(0.08), with: .color(light.line))
        var over = context
        over.translateBy(x: 0, y: -radius * 0.45)
        GearLetters(words: plate.figure, size: radius * 0.56, width: radius * 1.36, ink: ink).paint(in: over)
        guard let unit = plate.unit else { return }
        var under = context
        under.translateBy(x: 0, y: radius * 0.48)
        GearLetters(words: unit, size: radius * 0.38, width: radius * 1.2, ink: ink).paint(in: under)
    }
}

#Preview {
    let lifts = [
        ("Overhead Press", "+5"), ("Preacher Curl", "+5"), ("Smith Squat", "+25"), ("Hip Abduction", "+10"),
        ("Dumbbell Bench", "+12.5"), ("Sumo Deadlift", "+25"), ("Push Press", "+5"), ("Row", "+95"),
    ]
    VStack {
        ForEach([1, 3, 5, 8], id: \.self) { count in
            GainRackView(
                rack: GainRack(
                    lifts.prefix(count).map {
                        .init(id: $0.0, name: $0.0, figure: $0.1, unit: "reps", isGain: count != 3, spoken: $0.0)
                    }, isTall: false), light: .day)
        }
    }
    .frame(width: 402)
    .background(Color.cyan)
}
