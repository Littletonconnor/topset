import SwiftUI

/// The mountains, the ground and the sky at one hour, with nobody in them:
/// what the bar stands in on a widget, and the back of a lifter's scene. It
/// fills its frame and says nothing to VoiceOver.
public struct Landscape: View {
    private let light: TrailLight
    private let layout: LiftSceneLayout?
    private let leading: LeadingLand
    private let plate: CGRect?
    private let stage: Stage?

    /// - Parameters:
    ///   - light: the hour it is.
    ///   - leading: what stands on the leading side, where words may be.
    public init(light: TrailLight, leading: LeadingLand = .hills) {
        self.init(light: light, layout: nil, leading: leading)
    }

    /// Where the ground and the plate are for something that stands in front of them.
    public struct Stage: Equatable, Sendable {
        let foot: CGFloat
        private let sun: Sun

        /// Where the plate is.
        private enum Sun: Equatable {
            /// Shares of the picture, and a radius that is a share of its width.
            case share(CGPoint, radius: CGFloat)
            /// Points up from the picture's bottom, in from its trailing edge or in the middle.
            case behind(up: CGFloat, trailing: CGFloat?, radius: CGFloat)
            case at(CGPoint, radius: CGFloat)
        }

        /// - Parameters:
        ///   - foot: how tall the ground is, in points.
        ///   - sun: the middle of the plate, from 0 to 1 across the picture and down to the ground.
        ///   - radius: the plate's, as a share of the width.
        public init(foot: CGFloat, sun: CGPoint = CGPoint(x: 0.5, y: 0.7), radius: CGFloat = 0.25) {
            self.foot = foot
            self.sun = .share(sun, radius: radius)
        }

        /// The plate straight behind something that stands on the picture's bottom, however wide or tall that is.
        /// - Parameters:
        ///   - up: from the bottom to the middle of the thing, in points.
        ///   - trailing: from the trailing edge to its middle; nil when it stands in the middle.
        public init(foot: CGFloat, up: CGFloat, trailing: CGFloat? = nil, radius: CGFloat) {
            self.foot = foot
            sun = .behind(up: up, trailing: trailing, radius: radius)
        }

        /// The plate round this point.
        public init(foot: CGFloat, behind middle: CGPoint, radius: CGFloat) {
            self.foot = foot
            sun = .at(middle, radius: radius)
        }

        func plate(in size: CGSize) -> CGRect {
            switch sun {
            case .share(let sun, let radius):
                CGRect(
                    center: CGPoint(x: size.width * sun.x, y: (size.height - foot) * sun.y),
                    radius: size.width * radius)
            case .behind(let up, let trailing, let radius):
                CGRect(
                    center: CGPoint(x: trailing.map { size.width - $0 } ?? size.width / 2, y: size.height - up),
                    radius: radius)
            case .at(let middle, let radius): CGRect(center: middle, radius: radius)
            }
        }
    }

    /// The land behind a podium, a rack or a shelf.
    public init(light: TrailLight, stage: Stage) {
        self.init(light: light, layout: nil, leading: .hills, stage: stage)
    }

    /// The land with its plate where a picture of its own needs it.
    init(light: TrailLight, plate: CGRect) {
        self.init(light: light, layout: nil, leading: .hills, plate: plate)
    }

    /// The land round a lifter who stands where `layout` says.
    init(
        light: TrailLight, layout: LiftSceneLayout?, leading: LeadingLand, plate: CGRect? = nil, stage: Stage? = nil
    ) {
        self.light = light
        self.layout = layout
        self.leading = leading
        self.plate = plate
        self.stage = stage
    }

    public var body: some View {
        Canvas { context, size in
            // With nobody in it the plate is low, clear of the words over the sky.
            let low = CGRect(
                x: size.width * 0.72 - size.height * 0.24, y: size.height * 0.46, width: size.height * 0.48,
                height: size.height * 0.48)
            let painter = LandPainter(
                size: size, light: light, sun: plate ?? stage?.plate(in: size) ?? layout?.sun ?? low)
            let floor = stage.map { size.height - $0.foot } ?? layout?.floor ?? size.height * 0.86
            let edge = { (x: CGFloat) in floor + 1.5 * sin(x / max(size.width, 1) * 6) }
            painter.sky(hasWords: layout?.hasWordsBeside == true, in: context)
            let hills = hills
            painter.mountains(.init(peaks: hills.far, inks: light.far, foot: floor + 4), in: context)
            painter.haze(foot: floor, height: size.height * 0.26, opacity: 0.45, in: context)
            painter.mountains(.init(peaks: hills.near, inks: light.near, foot: floor + 6), in: context)
            painter.haze(foot: floor, height: size.height * 0.07, opacity: 0.28, in: context)
            painter.ground(under: edge, from: floor, in: context)
            // The plate's light on the ground in front of whoever stands there.
            var front = context
            front.clip(to: Path(CGRect(x: 0, y: floor + 2, width: size.width, height: size.height)))
            painter.sunlight(
                .init(
                    center: CGPoint(x: painter.sun.midX, y: floor + 1), radius: painter.sun.width * 0.75, opacity: 0.4,
                    flat: 0.16), in: front)
            switch layout?.place {
            case .treadmill?, .gym?:
                if let layout { GymPainter(layout: layout, light: light).paint(in: context) }
            case .pool?:
                if let layout { PoolPainter(layout: layout, light: light).paint(in: context) }
            case .land?, nil: break
            }
            painter.grain(in: context)
        }
        .accessibilityHidden(true)
    }

    private var hills: (far: [Peak], near: [Peak]) {
        switch leading {
        case .hills:
            (layout?.hasWordsBeside == true ? LandPainter.farUnderWords : LandPainter.far, LandPainter.near)
        case .lowHills: (LandPainter.farLow, LandPainter.nearLow)
        case .openSky: (LandPainter.farPastWords, LandPainter.nearPastWords)
        }
    }
}

/// What stands on the leading side of a scene, where its words go.
public enum LeadingLand: Sendable {
    case hills
    /// Words fill most of that side, so its hills stay under them.
    case lowHills
    /// Words reach the ground, so nothing but sky is behind them.
    case openSky
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            Landscape(light: light).frame(height: 148).clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
