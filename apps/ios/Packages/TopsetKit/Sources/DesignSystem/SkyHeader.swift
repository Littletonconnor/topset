import SwiftUI

/// The top of a page about something done: a few words on a sky as wide as the screen, the picture of it standing on
/// the ground, and more words on the ground. It goes in a `SkyPage`.
public struct SkyHeader<Words: View, Ground: View>: View {
    private let picture: HeaderPicture
    private let place: SkyPlace
    private let light: TrailLight
    private let startsBesideBar: Bool
    private let isBeside: Bool
    private let opens: KettlebellRack.Opens?
    private let words: Words
    private let ground: Ground

    @Environment(\.dynamicTypeSize) private var typeSize

    /// How much of the width words beside the picture take.
    private static var share: CGFloat { 0.6 }

    /// - Parameters:
    ///   - startsBesideBar: the first words stand beside the bar's buttons, on a tab with none on the leading side.
    ///   - isBeside: a few short words stand to the left of a lone lifter; at the largest text they go over it.
    ///   - opens: a tap on one of a rack's shelves, or on a pin.
    ///   - words: over the picture, in the sky's own ink.
    ///   - ground: under it, on the ground, in white.
    public init(
        _ picture: HeaderPicture, place: SkyPlace, light: TrailLight, startsBesideBar: Bool = false,
        isBeside: Bool = false, opens: KettlebellRack.Opens? = nil,
        @ViewBuilder words: () -> Words, @ViewBuilder ground: () -> Ground
    ) {
        self.picture = picture
        self.place = place
        self.light = light
        self.startsBesideBar = startsBesideBar
        self.isBeside = isBeside
        self.opens = opens
        self.words = words()
        self.ground = ground()
    }

    public var body: some View {
        let beside = isBeside && !typeSize.isAccessibilitySize
        let room = beside ? StandRoom.beside : .header
        let height = picture.height(width: place.width, in: room)
        SkyStage(
            place: place, light: light, height: beside ? nil : height, startsBesideBar: startsBesideBar
        ) {
            if !beside { words }
        } chart: {
            // Words taller than the lifter beside them make the sky taller, never run up under the clock.
            ZStack(alignment: .bottomLeading) {
                HeaderPictureView(picture: picture, light: light, room: room, opens: opens)
                    .frame(height: height)
                if beside {
                    VStack(alignment: .leading, spacing: 0) { words }
                        .onSky(light)
                        .frame(maxWidth: place.width * Self.share, alignment: .leading)
                        .padding(.leading, Space.s5)
                        .padding(.vertical, Space.s4)
                }
            }
        } ground: {
            ground
                .font(.topsetBody)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
        } sky: { chart in
            let plate = picture.plate(in: chart, room: room)
            OpenSky(
                light: light, clear: chart.maxY - height, floor: chart.maxY - picture.foot,
                plate: CGPoint(x: plate.middle.x + place.margin, y: plate.middle.y), radius: plate.radius,
                isLow: picture.isPins)
        }
    }
}

/// The words of a `SkyHeader`: a quiet line, the one big thing, and what stands behind it.
public struct SkyWords: View {
    private let eyebrow: String?
    private let title: String
    private let unit: String?
    private let detail: String?
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 44

    /// - Parameter unit: "lb", set smaller after a title that is a number.
    public init(eyebrow: String? = nil, title: String, unit: String? = nil, detail: String? = nil) {
        self.eyebrow = eyebrow
        self.title = title
        self.unit = unit
        self.detail = detail
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let eyebrow { DottedText(verbatim: eyebrow).font(.topsetHeadline) }
            headline
                .font(.system(size: min(size, 64), weight: .bold))
                .tracking(-1)
                .lineLimit(3)
                .minimumScaleFactor(0.6)
            if let detail { DottedText(verbatim: detail).font(.topsetBody).padding(.top, 2) }
        }
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var headline: Text {
        guard let unit else { return Text(verbatim: title) }
        let small = Text(verbatim: unit).font(.system(size: min(size, 64) * 0.5, weight: .semibold))
        return Text("\(Text(verbatim: title)) \(small)")
    }
}
