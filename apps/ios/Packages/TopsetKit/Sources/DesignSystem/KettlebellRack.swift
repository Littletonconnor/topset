import SwiftUI

/// A gym's rack with a kettlebell on it for each workout, gold for one with a new best: a shelf for each month, or for
/// each person. The names stand on the front of the shelves. A tap on a shelf opens it, when there is something to open.
public struct KettlebellRack: View {
    private let shelves: [KettlebellShelf]
    private let light: TrailLight
    private let step: CGFloat
    private let onOpen: ((KettlebellShelf.ID) -> Void)?

    public init(_ shelves: [KettlebellShelf], light: TrailLight, onOpen: ((KettlebellShelf.ID) -> Void)? = nil) {
        self.init(shelves, light: light, step: KettlebellRackShape.usual, onOpen: onOpen)
    }

    /// - Parameter step: from one shelf to the next.
    init(
        _ shelves: [KettlebellShelf], light: TrailLight, step: CGFloat,
        onOpen: ((KettlebellShelf.ID) -> Void)? = nil
    ) {
        self.shelves = shelves
        self.light = light
        self.step = step
        self.onOpen = onOpen
    }

    /// How tall it stands.
    static func height(_ shelves: Int, step: CGFloat = KettlebellRackShape.usual) -> CGFloat {
        KettlebellRackShape(width: 0, shelves: shelves, hasFaces: false, step: step).height
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = KettlebellRackShape(
                width: proxy.size.width, shelves: shelves.count, hasFaces: shelves.contains { $0.owner != nil },
                step: step)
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
                            height: step,
                            alignment: .bottom
                        )
                        .offset(
                            x: KettlebellRackShape.margin,
                            y: shape.top(index) + KettlebellRackShape.front + 3 - step)
                }
            }
        }
        .frame(height: Self.height(shelves.count, step: step))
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
                if shelf.detail != nil { Text(verbatim: shelf.tally) }
                Spacer(minLength: 0)
                Text(verbatim: shelf.detail ?? shelf.tally)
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
        let (count, bests) = (shelf.count, shelf.bests)
        return [
            count == 1 ? String(localized: "1 workout") : String(localized: "\(count) workouts"),
            bests == 0
                ? nil : bests == 1 ? String(localized: "1 new best") : String(localized: "\(bests) new bests"),
            shelf.detail,
        ].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ", ")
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
