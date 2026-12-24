import SwiftUI

/// The top of a lift's page: the lifter's level as one loaded bar in its rack,
/// blue once it is theirs and faint until then, with the lift and the level in
/// words beside it. A tap opens the whole rack. At the largest text sizes the
/// picture goes and the words stay.
public struct LevelCard: View {
    private let title: String
    private let level: String
    private let detail: String?
    private let bar: RackBar
    private let isReached: Bool
    private let light: TrailLight
    private let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - title: the lift.
    ///   - level: "Intermediate", or what to do to find it.
    ///   - detail: how far the next level is, or what is missing.
    ///   - bar: the level's weight.
    ///   - isReached: whether the level is the lifter's own.
    public init(
        title: String, level: String, detail: String?, bar: RackBar, isReached: Bool,
        light: TrailLight = .init(at: .now), action: @escaping () -> Void
    ) {
        self.title = title
        self.level = level
        self.detail = detail
        self.bar = bar
        self.isReached = isReached
        self.light = light
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            if typeSize.isAccessibilitySize {
                words(ink: Palette.ink, link: AnyShapeStyle(.tint), quiet: Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Space.s1)
                    .contentShape(.rect)
            } else {
                picture
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Shows every level"))
    }

    private var picture: some View {
        InTheSky(height: { max(SceneSize.strip.height, $0 + Self.land) }) {
            words(ink: light.ink, link: AnyShapeStyle(light.ink), quiet: light.ink)
                .padding([.top, .leading], Space.s4)
                .padding(.trailing, RackLayout.stripWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background {
            GeometryReader { proxy in
                let layout = RackLayout(strip: proxy.size, bar: bar)
                RackLand(layout: layout, light: light, level: 0)
                Canvas { context, _ in
                    RackPainter(layout: layout, bars: [bar], mine: isReached ? 0 : nil, light: light)
                        .paint(in: context)
                }
                .accessibilityHidden(true)
            }
        }
        .clipShape(.rect(cornerRadius: Radius.xl))
        .contentShape(.rect(cornerRadius: Radius.xl))
    }

    /// The ground and a little sky under the words.
    private nonisolated static let land: CGFloat = 20

    private func words(ink: Color, link: AnyShapeStyle, quiet: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(ink)
            HStack(spacing: Space.s1) {
                Text(verbatim: level)
                Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
            }
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(link)
            if let detail { Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(quiet) }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    let plates = [45.0, 35, 5].map { WeightPlate($0, metric: false) }
    VStack {
        ForEach([TrailLight.day, .dusk, .night], id: \.self) { light in
            LevelCard(
                title: "Barbell Bench Press", level: "Intermediate", detail: "4 more to Advanced",
                bar: RackBar(name: "", weight: nil, load: .plates(plates)), isReached: light != .night, light: light
            ) {}
        }
    }
    .padding()
}
