import SwiftUI

/// A trophy with whoever won it in the bowl, looking over the rim: the cup is set down, then they pop up. With nobody
/// given it is the cup alone. It says nothing to VoiceOver: the words beside it do.
public struct WinnersCup<Face: View>: View {
    private let mark: TrophyCup.Mark
    private let winners: [String]
    private let height: CGFloat
    private let face: (String, CGFloat) -> Face

    /// As many as fit in the bowl.
    static var most: Int { 3 }

    /// - Parameters:
    ///   - winners: their athlete ids; the first three are shown.
    ///   - height: the cup's own; the faces need `rise` over it.
    ///   - face: a person's round picture at the size it's given.
    public init(
        _ mark: TrophyCup.Mark, winners: [String], height: CGFloat,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.mark = mark
        self.winners = Array(winners.prefix(Self.most))
        self.height = height
        self.face = face
    }

    public var body: some View {
        TrophyCup(mark)
            .frame(width: height / TrophyCup.tall, height: height)
            .overlay(alignment: .top) { if !winners.isEmpty { faces } }
            .padding(.top, winners.isEmpty ? 0 : size * Self.over)
            .accessibilityHidden(true)
    }

    /// How much of a face is over the rim.
    private static var over: CGFloat { 0.8 }

    /// One fills the bowl's mouth; several squeeze in.
    private var size: CGFloat { height * (winners.count == 1 ? 0.36 : 0.24) }

    private var faces: some View {
        HStack(spacing: -size * 0.46) {
            ForEach(winners, id: \.self) { id in
                face(id, size).overlay { Circle().stroke(.white, lineWidth: max(1.5, size / 26)) }
            }
        }
        .fixedSize()
        .modifier(PopUp(depth: size))
        // The rim is a little way down the cup's own frame.
        .offset(y: height * 0.11 - size * Self.over)
        .frame(width: height / TrophyCup.tall, height: height, alignment: .top)
        .clipShape(AboveTheRim())
    }
}

/// Everything over the cup's near edge, so whoever is in it stands inside the opening.
private nonisolated struct AboveTheRim: Shape {
    func path(in rect: CGRect) -> Path {
        let cup = CupPainter.size
        return Path { path in
            path.addRect(
                CGRect(
                    x: -cup.width, y: -cup.height, width: cup.width * 3, height: cup.height + CupPainter.opening.midY))
            path.addEllipse(in: CupPainter.opening)
        }
        .applying(CupPainter.fit(rect.size))
    }
}

/// Up out of the cup, once it is standing.
private struct PopUp: ViewModifier {
    let depth: CGFloat

    func body(content: Content) -> some View {
        Arriving { progress in
            let up = Turns.share(1, of: 2, at: progress)
            content
                .offset(y: depth * 0.8 * (1 - up) * (1 - up))
                .opacity(min(1, up * 4))
        }
    }
}

#Preview {
    HStack(alignment: .bottom) {
        WinnersCup(.init("figure.run", color: .green), winners: ["Z"], height: 200) { id, size in
            FriendFace(id: id, name: id, size: size, color: .red)
        }
        WinnersCup(.init("trophy", color: .red), winners: ["M", "J", "A"], height: 110) { id, size in
            FriendFace(id: id, name: id, size: size, color: .purple)
        }
        WinnersCup(.init("figure.run", color: .green), winners: ["Z"], height: 56) { id, size in
            FriendFace(id: id, name: id, size: size, color: .red)
        }
    }
    .padding()
    .background(TrailLight.day.sky[2])
}
