import SwiftUI

/// Whoever has won the most, on blocks: a cup each, their face on the front
/// and how many they have won. It stands on the bottom of its frame over a
/// `Landscape`, and says nothing to VoiceOver: the words beside it do.
public struct Podium<Face: View>: View {
    private let blocks: [PodiumBlock]
    private let size: PodiumSize
    private let light: TrailLight
    private let face: (String, CGFloat) -> Face

    /// How tall it is, whoever is on it.
    public static func height(_ size: PodiumSize) -> CGFloat { PodiumShape.height(size) }

    /// - Parameters:
    ///   - blocks: from left to right.
    ///   - face: a person's round picture at the size it's given.
    public init(
        _ blocks: [PodiumBlock], size: PodiumSize, light: TrailLight,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.blocks = blocks
        self.size = size
        self.light = light
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = PodiumShape(
                width: proxy.size.width, height: proxy.size.height, count: blocks.count, size: size)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    for (index, block) in blocks.enumerated() {
                        BlockPainter(front: shape.front(index, place: block.place), light: light).paint(in: context)
                    }
                }
                ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                    let front = shape.front(index, place: block.place)
                    let cup = shape.cup(index, place: block.place)
                    TrophyCup(block.mark)
                        .frame(width: cup.width, height: cup.height)
                        .position(cup.center)
                    label(of: block).frame(width: front.width, height: front.height, alignment: .top)
                        .position(front.center)
                }
            }
        }
        .frame(height: Self.height(size))
        .accessibilityHidden(true)
    }

    private func label(of block: PodiumBlock) -> some View {
        VStack(spacing: 2) {
            face(block.id, size.face).overlay { Circle().stroke(.white, lineWidth: 2) }
            if block.mark != nil {
                Text(verbatim: "\(block.count)")
                    .font(size == .page ? .topsetTitle2 : .topsetHeadline)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .dynamicTypeSize(...DynamicTypeSize.large)
            }
        }
        .padding(.top, Space.s2)
    }
}

/// Draws one block, with the light along its top and its near side.
private struct BlockPainter {
    let front: CGRect
    let light: TrailLight

    func paint(in context: GraphicsContext) {
        let top = LandPainter.shape([
            CGPoint(x: front.minX + 7, y: front.minY - 9), CGPoint(x: front.maxX - 7, y: front.minY - 9),
            CGPoint(x: front.maxX, y: front.minY), CGPoint(x: front.minX, y: front.minY),
        ])
        context.fill(top, with: LandPainter.down(light.standTop, from: front.minY - 9, to: front.minY))
        context.fill(
            Path(front),
            with: .linearGradient(
                Gradient(colors: light.stand), startPoint: front.origin, endPoint: CGPoint(x: front.maxX, y: front.minY)
            ))
        LitEdge(
            from: CGPoint(x: front.minX + 1, y: front.minY), to: CGPoint(x: front.maxX - 1, y: front.minY), width: 2.2
        ).paint(light.rim, in: context)
        LitEdge(
            from: CGPoint(x: front.minX + 1, y: front.minY + 3), to: CGPoint(x: front.minX + 1, y: front.maxY - 2),
            width: 1.6, opacity: 0.5
        ).paint(light.rim, in: context)
    }
}

#Preview {
    Podium(
        [
            PodiumBlock(id: "Y", mark: .init("trophy", color: .red), count: 7, place: 2),
            PodiumBlock(id: "M", mark: .init("figure.run", color: .green), count: 9, place: 1),
            PodiumBlock(id: "A", mark: nil, count: 0, place: 3),
        ], size: .page, light: .day
    ) { id, size in FriendFace(id: id, name: id, size: size, color: .purple) }
    .background { Landscape(light: .day, stage: .init(foot: 70)) }
}
