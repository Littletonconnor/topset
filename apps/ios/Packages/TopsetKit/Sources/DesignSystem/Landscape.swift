import SwiftUI

/// The mountains, the ground and the sky at one hour, with nobody in them:
/// what the bar stands in on a widget, and the back of a lifter's scene. It
/// fills its frame and says nothing to VoiceOver.
public struct Landscape: View {
    private let light: TrailLight
    private let layout: LiftSceneLayout?
    private let hasLowHills: Bool

    /// - Parameters:
    ///   - light: the hour it is.
    ///   - hasLowHills: words fill the leading side, so its hills stay under them.
    public init(light: TrailLight, hasLowHills: Bool = false) {
        self.init(light: light, layout: nil, hasLowHills: hasLowHills)
    }

    /// The land round a lifter who stands where `layout` says.
    init(light: TrailLight, layout: LiftSceneLayout?, hasLowHills: Bool) {
        self.light = light
        self.layout = layout
        self.hasLowHills = hasLowHills
    }

    public var body: some View {
        Canvas { context, size in
            // With nobody in it the plate is low, clear of the words over the sky.
            let low = CGRect(
                x: size.width * 0.72 - size.height * 0.24, y: size.height * 0.46, width: size.height * 0.48,
                height: size.height * 0.48)
            let painter = LandPainter(size: size, light: light, sun: layout?.sun ?? low)
            let floor = layout?.floor ?? size.height * 0.86
            let edge = { (x: CGFloat) in floor + 1.5 * sin(x / max(size.width, 1) * 6) }
            painter.sky(in: context)
            let beside = layout?.hasWordsBeside == true ? LandPainter.farUnderWords : LandPainter.far
            let far = hasLowHills ? LandPainter.farLow : beside
            let near = hasLowHills ? LandPainter.nearLow : LandPainter.near
            painter.mountains(.init(peaks: far, inks: light.far, foot: floor + 4), in: context)
            painter.mountains(.init(peaks: near, inks: light.near, foot: floor + 6, seed: 40), in: context)
            context.fill(LandPainter.below(size, edge), with: .color(light.ground))
            context.stroke(
                LandPainter.along(from: -4, to: size.width + 4, edge), with: .color(light.edge), lineWidth: 1.4)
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
