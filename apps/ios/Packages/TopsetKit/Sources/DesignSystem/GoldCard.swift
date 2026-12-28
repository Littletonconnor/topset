import SwiftUI

/// The one gold card, for the leaderboard: where the lifter stands, beside what they stand for on
/// a sun plate. It looks the same at every hour and in light and dark mode, so it is never taken
/// for one of the land's pictures under it.
public struct GoldCard: View {
    /// What stands in front of the plate.
    public enum Picture: Equatable, Sendable {
        /// A trophy with this plate on its front.
        case cup(TrophyCup.Mark)
        /// Someone doing this lift, by its catalog slug.
        case lift(String)
    }

    private let title: LocalizedStringKey
    private let detail: String
    private let picture: Picture

    @Environment(\.dynamicTypeSize) private var typeSize

    private static let height: CGFloat = 104

    /// - Parameter detail: the line under the title, where the lifter stands.
    public init(_ title: LocalizedStringKey, detail: String, picture: Picture) {
        self.title = title
        self.detail = detail
        self.picture = picture
    }

    public var body: some View {
        // The largest text needs the whole card.
        let hasPicture = !typeSize.isAccessibilitySize
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetTitle2)
                Text(verbatim: detail).font(.topsetCallout.weight(.medium))
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if hasPicture { Color.clear.frame(width: GoldStage.room, height: 1) }
            Chevron(on: .day)
        }
        .onSky(.day)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: Self.height)
        .background(alignment: .bottomTrailing) { if hasPicture { GoldStage(picture: picture) } }
        .background { gold }
        .clipShape(.rect(cornerRadius: Radius.xl))
        .contentShape(.rect(cornerRadius: Radius.xl))
    }

    private var gold: some View {
        LinearGradient(
            stops: [
                .init(color: TrailLight.color(0xFFF4D0), location: 0),
                .init(color: TrailLight.color(0xFFE3A0), location: 0.62),
                .init(color: TrailLight.color(0xFBD27A), location: 1),
            ], startPoint: UnitPoint(x: 0, y: 0.35), endPoint: UnitPoint(x: 1, y: 0.65))
    }
}

/// The plate and what stands in front of it, in points from the card's bottom trailing corner,
/// so the two stay together however tall the words make the card.
private struct GoldStage: View {
    let picture: GoldCard.Picture

    /// What the words leave free for it, beside the arrow.
    static let room: CGFloat = 118
    private static let trailing: CGFloat = 92
    private static let up: CGFloat = 50
    private static let radius: CGFloat = 61
    private static let cup: CGFloat = 70
    private static let window: CGFloat = 92
    /// The cup's foot, from the card's bottom.
    private static let foot: CGFloat = 8

    var body: some View {
        ZStack {
            Canvas { context, size in paint(in: context, size) }
                .frame(width: Self.radius * 3.6, height: Self.radius * 3.6)
            switch picture {
            case .cup(let mark):
                TrophyCup(mark)
                    .frame(width: Self.cup, height: Self.cup * TrophyCup.tall)
                    .offset(y: Self.up - Self.foot - Self.cup * TrophyCup.tall / 2)
            case .lift(let id):
                LiftScene(id, light: .day)
                    .frame(width: Self.window, height: Self.window)
                    .clipShape(.circle)
                    .overlay { Circle().stroke(.white, lineWidth: 2) }
            }
        }
        // It runs past the card's edges, so only its middle has a place.
        .frame(width: 0, height: 0)
        .padding(.trailing, Self.trailing)
        .padding(.bottom, Self.up)
        .accessibilityHidden(true)
    }

    private func paint(in context: GraphicsContext, _ size: CGSize) {
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        let inks = PlateInks(
            rim: TrailLight.color(0xFFEDB8), face: TrailLight.color(0xF6C75B), hub: TrailLight.color(0xE3A03A))
        SunPlate(frame: CGRect(center: middle, radius: Self.radius), inks: inks, line: TrailLight.day.line)
            .paint(in: context)
        guard case .cup = picture else { return }
        var soft = context
        soft.addFilter(.blur(radius: 2.5))
        let ground = middle.y + Self.up - Self.foot
        soft.fill(
            Path(ellipseIn: CGRect(x: middle.x - Self.cup * 0.42, y: ground - 5, width: Self.cup * 0.84, height: 9)),
            with: .color(TrailLight.color(0x7A4E12).opacity(0.4)))
    }
}

#Preview {
    ComponentGallery.goldCards.padding().background(Palette.bg)
}
