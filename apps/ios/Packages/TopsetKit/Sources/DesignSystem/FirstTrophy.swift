import SwiftUI

/// The first trophy, before anyone has won one: a single cup in front of the plate, and everyone who could take it
/// along the block it stands on, unless a list beside it has them. It stands on the bottom of its frame over a `Landscape` with its `stage`, and says
/// nothing to VoiceOver: the words beside it do.
public struct FirstTrophy<Face: View>: View {
    private let people: [String]
    private let size: PodiumSize
    private let light: TrailLight
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - people: everyone's ids, the lifter's first; empty leaves the block bare.
    ///   - face: a person's round picture at the size it's given.
    public init(
        _ people: [String], size: PodiumSize, light: TrailLight, @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.people = people
        self.size = size
        self.light = light
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = FirstTrophyShape(width: proxy.size.width, people: people.count, size: size)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in BlockPainter(front: shape.front, light: light).paint(in: context) }
                SetDown { TrophyCup(.open).frame(width: shape.cup.width, height: shape.cup.height) }
                    .position(shape.cup.center)
                ForEach(Array(people.prefix(shape.faces).enumerated()), id: \.element) { index, id in
                    face(id, size.face).overlay { Circle().stroke(.white, lineWidth: 2) }
                        .position(x: shape.across(index), y: shape.front.midY)
                }
            }
        }
        .frame(height: FirstTrophyShape(width: 0, people: people.count, size: size).height)
        .accessibilityHidden(true)
    }
}

extension Landscape.Stage {
    /// The plate straight behind the first trophy.
    /// - Parameters:
    ///   - under: the room between the block and the picture's bottom.
    ///   - hasFaces: whether people stand along the block.
    public static func firstTrophy(
        _ size: PodiumSize, foot: CGFloat, under: CGFloat, hasFaces: Bool = true
    ) -> Self {
        let shape = FirstTrophyShape(width: 0, people: hasFaces ? 1 : 0, size: size)
        return .init(foot: foot, up: under + shape.height - shape.cup.midY, radius: shape.plate)
    }
}

/// Where the first trophy, its block and the faces go.
struct FirstTrophyShape: Equatable {
    let width: CGFloat
    let people: Int
    let size: PodiumSize

    /// More faces than this along one block are too small a part of each to tell apart.
    var faces: Int { min(people, 10) }

    private var cupWidth: CGFloat { size == .page ? 132 : 84 }
    /// A bare block is lower: it has no faces to hold.
    private var tall: CGFloat { people < 1 ? 40 : size == .page ? 76 : 56 }
    private static let margin: CGFloat = 16

    private var cupHeight: CGFloat { cupWidth * TrophyCup.tall }
    /// The radius of the plate behind the cup.
    var plate: CGFloat { cupHeight * 0.6 }

    /// Room for the plate too, so words over it never touch it.
    var height: CGFloat { plate + cupHeight / 2 + 3 + tall }

    /// The block's front, wide enough for everyone.
    var front: CGRect {
        let wanted = max(cupWidth * 1.7, CGFloat(faces) * (size.face + 10) + 26)
        let wide = max(min(wanted, width - Self.margin * 2), 1)
        return CGRect(x: (width - wide) / 2, y: height - tall, width: wide, height: tall)
    }

    var cup: CGRect {
        CGRect(x: (width - cupWidth) / 2, y: plate - cupHeight / 2, width: cupWidth, height: cupHeight)
    }

    /// The middle of a face. They overlap once there are too many to stand side by side.
    func across(_ index: Int) -> CGFloat {
        let step = min(size.face + 10, (front.width - 20 - size.face) / CGFloat(max(faces - 1, 1)))
        return width / 2 + step * (CGFloat(index) - CGFloat(faces - 1) / 2)
    }
}

#Preview {
    FirstTrophy(["Y", "M", "J", "Z"], size: .page, light: .day) { id, size in
        FriendFace(id: id, name: id, size: size, color: .purple)
    }
    .padding(.top, 60)
    .padding(.bottom, Space.s6)
    .background { Landscape(light: .day, stage: .firstTrophy(.page, foot: 72, under: Space.s6)) }
}
