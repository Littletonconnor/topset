import SwiftUI

/// Someone standing on a level: 0 is the lowest.
public struct LevelStander: Identifiable, Equatable, Sendable {
    public let id: String
    public let level: Int

    public init(id: String, level: Int) {
        self.id = id
        self.level = level
    }
}

/// Strength as a hill: each level a step up it, everyone's face on the one
/// they have reached, and what is left to climb in front of them. The words
/// over the sky are the caller's, set in `TrailLight`'s ink. It says nothing
/// to VoiceOver: the words beside it do.
public struct LevelHill<Face: View>: View {
    private let levels: [String]
    private let standers: [LevelStander]
    private let me: String?
    private let light: TrailLight
    private let faceSize: CGFloat
    private let face: (LevelStander) -> Face

    /// - Parameters:
    ///   - levels: each level's name, lowest first.
    ///   - standers: whoever has a level, the one to stand in front first.
    ///   - me: whose pin has the blue ring.
    ///   - faceSize: the size `face` draws itself.
    public init(
        levels: [String], standers: [LevelStander], me: String? = nil, light: TrailLight,
        faceSize: CGFloat = 32,
        @ViewBuilder face: @escaping (LevelStander) -> Face
    ) {
        self.levels = levels
        self.standers = standers
        self.me = me
        self.light = light
        self.faceSize = faceSize
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = LevelHillLayout(size: proxy.size, levels: levels.count, faceSize: faceSize)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    ClimbPainter(shape: layout.shape, light: light, reached: nil, flagged: false).paint(in: context)
                }
                ForEach(levels.indices, id: \.self) { level in
                    Text(verbatim: levels[level])
                        .font(.topsetLabel)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .inFixedShape()
                        .foregroundStyle(.white)
                        .frame(width: layout.shape.column - 4)
                        .position(x: layout.shape.across(Double(level)), y: proxy.size.height - 16)
                }
                // The first is drawn last, so they stand in front.
                ForEach(standers.reversed()) { stander in
                    TrailPin(light: light, faceSize: faceSize, mine: stander.id == me) { face(stander) }
                        .position(layout.place(of: stander, among: standers))
                }
            }
        }
        .motion(.layout, value: standers)
        .accessibilityHidden(true)
    }
}

/// Where each level and face goes on the hill.
struct LevelHillLayout: Equatable {
    let size: CGSize
    let levels: Int
    let faceSize: CGFloat

    var shape: ClimbShape {
        ClimbShape(
            size: size, weeks: (0..<max(levels, 1)).map { 0.06 + 0.94 * Double($0) / Double(max(levels - 1, 1)) })
    }

    /// The middle of a face's pin, its point on the level. People on the
    /// same level stand side by side, closer together the more there are.
    func place(of stander: LevelStander, among all: [LevelStander]) -> CGPoint {
        let beside = all.filter { $0.level == stander.level }
        let turn = beside.firstIndex(of: stander) ?? 0
        let foot = shape.point(Double(stander.level))
        let gap = min(faceSize * 0.8, shape.column * 1.2 / CGFloat(max(beside.count - 1, 1)))
        let aside = (CGFloat(turn) - CGFloat(beside.count - 1) / 2) * gap
        let edge = faceSize / 2 + 6
        let tip = CGPoint(x: min(max(foot.x + aside, edge), size.width - edge), y: foot.y - 3)
        return TrailPin<EmptyView>.middle(tip: tip, faceSize: faceSize)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            LevelHill(
                levels: ["Beginner", "Novice", "Intermediate", "Advanced", "Elite"],
                standers: [
                    .init(id: "a", level: 2), .init(id: "b", level: 2), .init(id: "c", level: 3),
                    .init(id: "d", level: 0),
                ], light: light
            ) { _ in Circle().fill(Palette.plateRed).frame(width: 32, height: 32) }
            .frame(height: 190)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
