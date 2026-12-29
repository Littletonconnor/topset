import SwiftUI

/// A gym's rack with a kettlebell on it for each workout, gold for one with a new best: a shelf for each month, or for
/// each person. The names stand on the front of the shelves. A tap on a shelf opens it, when there is something to open.
public struct KettlebellRack: View {
    private let shelves: [KettlebellShelf]
    private let light: TrailLight
    private let onOpen: ((KettlebellShelf.ID) -> Void)?

    public init(_ shelves: [KettlebellShelf], light: TrailLight, onOpen: ((KettlebellShelf.ID) -> Void)? = nil) {
        self.shelves = shelves
        self.light = light
        self.onOpen = onOpen
    }

    /// How tall it stands.
    static func height(_ shelves: Int) -> CGFloat {
        KettlebellRackShape(width: 0, shelves: shelves, hasFaces: false).height
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = KettlebellRackShape(
                width: proxy.size.width, shelves: shelves.count, hasFaces: shelves.contains { $0.owner != nil })
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in
                        KettlebellPainter(shape: shape, shelves: shelves, light: light, progress: progress)
                            .paint(in: context)
                    }
                }
                .accessibilityHidden(true)
                ForEach(Array(shelves.enumerated()), id: \.element.id) { index, shelf in
                    row(shelf, shape: shape)
                        .frame(
                            width: max(shape.width - KettlebellRackShape.margin * 2, 0),
                            height: KettlebellRackShape.step,
                            alignment: .bottom
                        )
                        .offset(
                            x: KettlebellRackShape.margin,
                            y: shape.top(index) + KettlebellRackShape.front + 3 - KettlebellRackShape.step)
                }
            }
        }
        .frame(height: Self.height(shelves.count))
    }

    @ViewBuilder
    private func row(_ shelf: KettlebellShelf, shape: KettlebellRackShape) -> some View {
        if let onOpen, shelf.owner?.isMe != true {
            Button {
                onOpen(shelf.id)
            } label: {
                words(shelf)
            }
            .buttonStyle(.plain)
        } else {
            words(shelf)
        }
    }

    private func words(_ shelf: KettlebellShelf) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            if let owner = shelf.owner {
                FriendFace(
                    id: owner.id, name: shelf.name, me: owner.isMe, size: KettlebellRackShape.face, color: shelf.color
                )
                .padding(.leading, Space.s1)
                .padding(.bottom, 3)
            }
            HStack(spacing: Space.s2) {
                Text(verbatim: shelf.name).fontWeight(.semibold)
                if shelf.detail != nil { Text(verbatim: shelf.bells.count.formatted()) }
                Spacer(minLength: 0)
                Text(verbatim: shelf.detail ?? shelf.bells.count.formatted())
                // A face already looks like something to tap.
                if onOpen != nil, shelf.owner == nil { Chevron(on: light) }
            }
            .font(.topsetFootnote)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(.white)
            .padding(.horizontal, Space.s2)
            .frame(height: KettlebellRackShape.front)
        }
        // Words on the front of a shelf; the page's own words say the same at the largest text.
        .inFixedShape()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: shelf.name))
        .accessibilityValue(Text(verbatim: spoken(shelf)))
    }

    /// "14 workouts, 1 new best, Upper, today".
    private func spoken(_ shelf: KettlebellShelf) -> String {
        let count = shelf.bells.count
        let bests = shelf.bells.count(where: { $0 })
        return [
            count == 1 ? String(localized: "1 workout") : String(localized: "\(count) workouts"),
            bests == 0
                ? nil : bests == 1 ? String(localized: "1 new best") : String(localized: "\(bests) new bests"),
            shelf.detail,
        ].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

private struct KettlebellPainter {
    let shape: KettlebellRackShape
    let shelves: [KettlebellShelf]
    let light: TrailLight
    let progress: Double

    private static let edge = GraphicsContext.Shading.color(TrailLight.color(0x061A26).opacity(0.75))

    func paint(in context: GraphicsContext) {
        for x in [KettlebellRackShape.margin, shape.width - KettlebellRackShape.margin] { post(at: x, in: context) }
        for (index, shelf) in shelves.enumerated() {
            let top = shape.top(index)
            self.shelf(at: top, in: context)
            let share = Turns.share(index, of: shelves.count, at: progress)
            let places = shape.bells(shelf.bells.count, of: shelf.item)
            for (place, isBest) in shelf.bells.enumerated() {
                let on = Turns.share(place, of: places.count, at: share)
                guard on > 0 else { continue }
                var placed = context
                placed.opacity = on
                placed.translateBy(x: places[place], y: top - CGFloat(1 - on) * 14)
                let color = shelf.color == .black ? TrailLight.color(0x4A5660) : shelf.color.fill
                let inks = isBest ? PlateSlab.Inks.gold : .init(color)
                if shelf.item == .kettlebell {
                    bell(inks, in: placed)
                } else {
                    RackItemPainter(inks: inks, light: light).paint(shelf.item, in: placed)
                }
            }
        }
    }

    private func post(at x: CGFloat, in context: GraphicsContext) {
        let ink = RackInks(light)
        let rect = CGRect(x: x - 5, y: 0, width: 10, height: shape.height)
        let outline = Path(roundedRect: rect, cornerRadius: 3)
        context.fill(outline, with: .color(ink.kit))
        context.fill(
            Path(CGRect(x: x - 3.6, y: 3, width: 1.6, height: shape.height - 6)),
            with: .color(ink.kit.mix(with: .white, by: 0.35)))
        for y in stride(from: 9, to: shape.height - 4, by: 11) as StrideTo<CGFloat> {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x + 0.6, y: y), radius: 1.5)),
                with: .color(ink.kit.mix(with: .white, by: 0.55)))
        }
        context.fill(
            Path(roundedRect: CGRect(x: x - 13, y: shape.height - 3, width: 26, height: 6), cornerRadius: 3),
            with: .color(ink.kit))
    }

    private func shelf(at top: CGFloat, in context: GraphicsContext) {
        let kit = RackInks(light).kit
        let left = KettlebellRackShape.margin
        let wide = shape.width - left * 2
        let front = CGRect(x: left - 3, y: top + 3, width: wide + 6, height: KettlebellRackShape.front)
        context.fill(Path(roundedRect: front, cornerRadius: 3), with: .color(kit))
        context.fill(
            Path(roundedRect: CGRect(x: left + 2, y: top - 1, width: wide - 4, height: 4), cornerRadius: 2),
            with: .color(kit.mix(with: .white, by: 0.45)))
    }

    /// A kettlebell standing at the start of `context`.
    private func bell(_ inks: PlateSlab.Inks, in context: GraphicsContext) {
        let handle = Path { path in
            path.move(to: CGPoint(x: -6.2, y: -15))
            path.addCurve(
                to: CGPoint(x: -3.6, y: -30), control1: CGPoint(x: -9.5, y: -24), control2: CGPoint(x: -7.5, y: -30))
            path.addLine(to: CGPoint(x: 3.6, y: -30))
            path.addCurve(
                to: CGPoint(x: 6.2, y: -15), control1: CGPoint(x: 7.5, y: -30), control2: CGPoint(x: 9.5, y: -24))
        }
        let round = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        context.stroke(handle, with: Self.edge, style: round(5))
        let steel = light.steel
        context.stroke(
            handle, with: across([steel.bright, steel.face, steel.dark], from: -8, to: 8), style: round(3.4))
        let body = Path { path in
            path.move(to: CGPoint(x: -6, y: 0))
            path.addCurve(
                to: CGPoint(x: 0, y: -19.4), control1: CGPoint(x: -14, y: -4), control2: CGPoint(x: -13.5, y: -19))
            path.addCurve(to: CGPoint(x: 6, y: 0), control1: CGPoint(x: 13.5, y: -19), control2: CGPoint(x: 14, y: -4))
            path.closeSubpath()
        }
        context.fill(body, with: across([inks.light, inks.face, inks.shade], from: -10, to: 10))
        context.stroke(body, with: Self.edge, lineWidth: 1.1)
        let middle = CGPoint(x: 0, y: -9.2)
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 4.3)), with: .color(.white.opacity(0.92)))
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 2.2)), with: .color(inks.face))
        let shine = Path { path in
            path.addArc(
                center: CGPoint(x: -1, y: -9.5), radius: 8.4, startAngle: .degrees(194), endAngle: .degrees(256),
                clockwise: false)
        }
        context.stroke(shine, with: .color(.white.opacity(0.6)), style: round(1.6))
    }

    private func across(_ colors: [Color], from left: CGFloat, to right: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: left, y: -10), endPoint: CGPoint(x: right, y: -4))
    }
}

#Preview {
    KettlebellRack(
        [
            .init(id: "a", name: "October", bells: Array(repeating: false, count: 14), color: .green),
            .init(id: "b", name: "November", bells: [false, true, false], color: .green),
            .init(id: "c", name: "December", bells: [], color: .green),
        ], light: .day
    )
    .frame(width: 402)
    .background(Color.cyan)
}
