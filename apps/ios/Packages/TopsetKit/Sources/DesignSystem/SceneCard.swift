import SwiftUI

/// The top of a page or a sheet: the lifter in the landscape at this hour,
/// with the first thing the page has to say over the sky. It grows with its
/// words, so they stay in the sky and never run into the hills. At the
/// largest text sizes the picture and the card go, so the words are a plain
/// heading and what the page is for fits on the screen.
public struct SceneCard<Badge: View>: View {
    private let subject: SceneSubject
    private let title: Text
    private let detail: Text?
    private let size: SceneSize
    private let light: TrailLight
    private let badge: Badge
    private var play: LiftPlay?

    /// - Parameters:
    ///   - exerciseID: the lift the page is about, or one that suits it.
    ///   - title: the page's first fact, never its name again.
    ///   - badge: who or what it is about, such as a face or an app's mark.
    public init(
        _ exerciseID: String, title: Text, detail: Text? = nil, size: SceneSize = .card,
        light: TrailLight = .init(at: .now), @ViewBuilder badge: () -> Badge
    ) {
        self.init(.lift(exerciseID), title: title, detail: detail, size: size, light: light, badge: badge)
    }

    init(
        _ subject: SceneSubject, title: Text, detail: Text?, size: SceneSize, light: TrailLight,
        @ViewBuilder badge: () -> Badge
    ) {
        self.subject = subject
        self.title = title
        self.detail = detail
        self.size = size
        self.light = light
        self.badge = badge()
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    public var body: some View {
        if typeSize.isAccessibilitySize {
            words(title: Palette.ink, detail: Palette.ink2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Space.s1)
        } else {
            // The lifter stands on the other side.
            InTheSky(width: { [size] in size.words(in: $0) }, height: { [size] in size.height(words: $0) }) {
                words(title: light.ink, detail: light.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding([.top, .leading], Space.s4)
            }
            .background {
                switch subject {
                case .lift(let id):
                    LiftScene(id, light: light, across: size.across, tallest: size.lifter).playing(play)
                case .tipping(let side): TippingBar(side: side, light: light)
                case .cast(let count): NotchedPlate(count: count, light: light)
                }
            }
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    /// The card with its lifter doing the lift. Nil leaves them still.
    func playing(_ play: LiftPlay?) -> Self {
        var card = self
        card.play = play
        return card
    }

    private func words(title ink: Color, detail quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            badge.padding(.bottom, Space.s1)
            title.font(size != .strip && !typeSize.isAccessibilitySize ? .topsetTitle2 : .topsetHeadline)
                .foregroundStyle(ink)
                .accessibilityAddTraits(.isHeader)
            detail?.font(.topsetFootnote).foregroundStyle(quiet)
        }
        .textCase(nil)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

/// What a scene shows.
enum SceneSubject {
    /// The lifter doing a lift, by its catalog slug.
    case lift(String)
    /// Then against now on one bar.
    case tipping(HeavierSide)
    /// A plate with a count cast on it.
    case cast(String)
}

extension SceneCard where Badge == EmptyView {
    /// Back then and today on one bar, which tips toward the heavier.
    public init(heavier: HeavierSide, title: Text, detail: Text? = nil, light: TrailLight = .init(at: .now)) {
        self.init(.tipping(heavier), title: title, detail: detail, size: .strip, light: light) { EmptyView() }
    }

    /// A count worth keeping, cast on a plate of its own.
    public init(cast count: Int, title: Text, detail: Text? = nil, light: TrailLight = .init(at: .now)) {
        self.init(.cast("\(count)"), title: title, detail: detail, size: .card, light: light) { EmptyView() }
    }

    public init(
        _ exerciseID: String, title: Text, detail: Text? = nil, size: SceneSize = .card,
        light: TrailLight = .init(at: .now)
    ) {
        self.init(exerciseID, title: title, detail: detail, size: size, light: light) { EmptyView() }
    }
}

/// How tall a scene is at the default text size.
public nonisolated enum SceneSize: Sendable {
    /// The top of a page.
    case card
    /// The top of a sheet that opens half way or with the keyboard up.
    case strip
    /// The top of a page whose lifter does the lift, with room to stand up in.
    case moving

    var height: CGFloat {
        switch self {
        case .card: 132
        case .strip: 88
        case .moving: 212
        }
    }

    /// How much of a scene is sky, from the top down to the near hills.
    static let sky = 0.64

    /// Where the lifter stands.
    var across: CGFloat { self == .moving ? 0.77 : 0.79 }
    /// The tallest the lifter and the plate behind them get, however many words the scene grows for.
    var lifter: CGFloat { self == .moving ? 151 : 111 }

    /// How far across words may reach in a scene this wide: they end before the plate.
    func words(in width: CGFloat) -> CGFloat { width * across - lifter / 2 - 8 }

    /// How tall the scene is so `words` of this height end above the hills.
    func height(words: CGFloat) -> CGFloat { max(height, (words / Self.sky).rounded(.up)) }
}

/// Words at the top of a scene as wide as it's offered, and tall enough that they end in the sky.
nonisolated struct InTheSky: Layout {
    /// How wide the words may be in a scene of a width: all of it, unless the scene says less.
    var width: @Sendable (CGFloat) -> CGFloat = { $0 }
    /// How tall the scene is for words of a height.
    let height: @Sendable (CGFloat) -> CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let words =
            subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width.map(width), height: nil)) ?? .zero
        return CGSize(width: proposal.width ?? words.width, height: height(words.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: width(bounds.width), height: nil))
    }
}

/// A `SceneCard` as the first section of a form or a list.
public struct SceneSection<Badge: View>: View {
    private let card: SceneCard<Badge>

    public init(_ card: SceneCard<Badge>) {
        self.card = card
    }

    public var body: some View {
        Section {
            card
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }
}

#Preview {
    Form {
        SceneSection(SceneCard("kettlebell-swing", title: Text("Rest 2:30"), detail: Text("On your big lifts")))
        SceneSection(SceneCard("walk", title: Text("Log a walk"), size: .strip, light: .dusk))
        Section { Text("The page") }
    }
}
