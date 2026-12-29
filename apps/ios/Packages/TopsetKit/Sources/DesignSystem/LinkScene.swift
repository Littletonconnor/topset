import SwiftUI
import UIKit

/// What Messages shows for a link: one scene at sunset, about what is on the other end of it. Everything in it is
/// public, so it holds a first name and never a face, and a weight only when the lifter shows weights.
public nonisolated enum LinkScene: Equatable, Sendable {
    /// A friend link: the sender on one end of the rope, whoever reads it on the other.
    case friend(name: String)
    /// A program sent to a friend: its name, a line or two about it, and a plate for each of its days.
    case program(name: String, lines: [String], days: [String])
    /// A finished workout: its lifts on the floor in the order done.
    case workout(name: String, tally: String, lifts: [WorkoutFloor.Lift])
    /// A PR on a straight bar: the set, with its own plates on the bar.
    case bar(figure: String, lift: String, plates: [WeightPlate])
    /// Any other PR, or one with its weight kept private: the lifter doing it.
    case lift(exerciseID: String, title: String, detail: String)

    /// A JPEG of it, 1200 × 630, the size link previews are drawn at; nil if it couldn't be drawn. Drawing takes the
    /// main actor for a moment, so it waits until the tap has shown; packing it as a JPEG happens off it.
    @MainActor
    public func jpeg() async -> Data? {
        if let last = Self.last, last.scene == self { return await last.jpeg.value }
        let renderer = ImageRenderer(content: LinkPicture(scene: self).environment(\.isSettled, true))
        renderer.scale = 3
        renderer.isOpaque = true
        guard let image = renderer.uiImage else { return nil }
        let packing = Task.detached(priority: .userInitiated) {
            [0.85, 0.6, 0.4].lazy.compactMap { image.jpegData(compressionQuality: $0) }
                .first { $0.count <= Self.most }
        }
        Self.last = (self, packing)
        return await packing.value
    }

    /// The server keeps no larger picture.
    private static let most = 200_000
    /// The share sheet and the upload want the same picture, one after the other.
    @MainActor private static var last: (scene: Self, jpeg: Task<Data?, Never>)?
}

/// A link's scene with its words, 400 × 210 points. Messages shows it about 300 points wide, so nothing in it is smaller
/// than 18.
struct LinkPicture: View {
    let scene: LinkScene

    static let size = CGSize(width: 400, height: 210)
    private let light = TrailLight.dusk

    var body: some View {
        ZStack {
            picture
            words
        }
        .inFixedShape()
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .dynamicTypeSize(.large)
    }

    @ViewBuilder
    private var picture: some View {
        switch scene {
        case .friend(let name):
            TugOfWar(
                left: ["them"], right: ["you"], pull: 0, me: nil, light: light, place: .underWords(height: 164)
            ) { side, size in
                side == "you"
                    ? pin(String(localized: "You"), size: size * 0.34, across: size, Palette.plateGreen)
                    : pin(String(name.prefix(1)).capitalized, size: size * 0.5, across: size, Palette.plateBlue)
            }
        case .program(_, _, let days):
            LoadedBar(plates: days.map { .init(color: .blue, name: $0) }, planned: days.count, leading: 206)
                .background { BarSky(light: light, share: 1) }
        case .workout(_, _, let lifts):
            // The lifters stand larger here than on a card, so the floor is laid out small and scaled up.
            WorkoutFloor(lifts, light: light)
                .frame(width: Self.size.width * 0.75, height: Self.size.height * 0.75)
                .scaleEffect(4 / 3)
        case .bar(_, _, let plates): BentBar(plates: plates, light: light)
        case .lift(let exerciseID, _, _):
            LiftScene(exerciseID, light: light, across: 0.76, leading: .openSky)
                .from(.init(across: 0.78, share: 1.12, sink: 0.17))
        }
    }

    @ViewBuilder
    private var words: some View {
        switch scene {
        case .friend(let name):
            title(String(localized: "You vs \(name)"), 38)
                .padding(.horizontal, 24)
                .padding(.top, 13)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        case .program(let name, let lines, _):
            beside(name, 36, lines, width: 186)
        case .workout(let name, let tally, _): above(name, 36, tally)
        case .bar(let figure, let lift, _): above(figure, 44, lift)
        case .lift(_, let name, let detail): beside(name, 40, [detail], width: 200)
        }
    }

    /// Words down the side the picture leaves open.
    private func beside(_ name: String, _ size: CGFloat, _ lines: [String], width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            title(name, size).maxLines(3)
            ForEach(lines, id: \.self) { detail($0) }
        }
        .frame(width: width, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.leading, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// Words in the sky over the picture.
    private func above(_ name: String, _ size: CGFloat, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            title(name, size).lineLimit(1).inFixedShape()
            detail(line)
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func title(_ words: String, _ size: CGFloat) -> some View {
        Text(verbatim: words)
            .font(.topsetPicture(size, .heavy))
            .tracking(-size * 0.02)
            .minimumScaleFactor(0.5)
            .onSky(light)
    }

    private func detail(_ words: String) -> some View {
        Text(verbatim: words)
            .font(.topsetPicture(18, .semibold))
            .minimumScaleFactor(0.8)
            .lineLimit(1).inFixedShape()
            .onSky(light)
    }

    private func pin(_ letter: String, size: CGFloat, across: CGFloat, _ color: Color) -> some View {
        Circle().fill(color)
            .overlay { Text(verbatim: letter).font(.topsetPicture(size, .bold)).foregroundStyle(.white) }
            .frame(width: across, height: across)
    }
}

#Preview {
    VStack {
        LinkPicture(scene: .friend(name: "Connor"))
        LinkPicture(
            scene: .program(
                name: "Strength and Size", lines: ["4 days a week", "8 weeks"],
                days: ["Upper", "Lower", "Upper", "Lower"]))
        LinkPicture(
            scene: .workout(
                name: "Lower", tally: "14 sets, 2 PRs",
                lifts: [
                    .init("back-squat", sets: 5), .init("romanian-deadlift", sets: 5), .init("leg-press", sets: 4),
                ]))
        LinkPicture(
            scene: .bar(
                figure: "255 × 6", lift: "Back Squat PR",
                plates: [45, 45, 10, 5].map { WeightPlate($0, metric: false) }))
        LinkPicture(scene: .lift(exerciseID: "back-squat", title: "Back Squat", detail: "New PR"))
    }
}
