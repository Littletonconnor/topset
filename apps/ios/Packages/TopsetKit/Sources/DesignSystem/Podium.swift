import SwiftUI

/// Whoever has won the most, on blocks: a cup each, their face on the front
/// and a label under it. It stands on the bottom of its frame over a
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
                    if let mark = block.mark {
                        let cup = shape.cup(index, place: block.place)
                        // The winner's last.
                        SetDown(PodiumShape.lowest - block.place, of: PodiumShape.lowest) {
                            TrophyCup(mark).frame(width: cup.width, height: cup.height)
                        }
                        .position(cup.center)
                    }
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
            if !block.label.isEmpty {
                Text(verbatim: block.label)
                    .font(size == .page ? .topsetTitle3 : .topsetHeadline)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .maxLines(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, Space.s1)
            }
        }
        .padding(.top, Space.s2)
    }
}

extension Landscape.Stage {
    /// The plate straight behind the winner's cup.
    /// - Parameter under: the room between the blocks and the picture's bottom.
    public static func podium(_ size: PodiumSize, foot: CGFloat, under: CGFloat) -> Self {
        let shape = PodiumShape(width: 0, height: PodiumShape.height(size), count: 3, size: size)
        let cup = shape.cup(1, place: 1)
        return .init(foot: foot, up: under + shape.height - cup.midY, radius: cup.width * 0.9)
    }
}

#Preview {
    Podium(
        [
            PodiumBlock(id: "Y", mark: .init("trophy", color: .red), label: "You", place: 2),
            PodiumBlock(id: "M", mark: .init("figure.run", color: .green), label: "Maya", place: 1),
            PodiumBlock(id: "A", mark: nil, label: "Alex", place: 3),
        ], size: .page, light: .day
    ) { id, size in FriendFace(id: id, name: id, size: size, color: .purple) }
    .background { Landscape(light: .day, stage: .podium(.page, foot: 70, under: 0)) }
}
