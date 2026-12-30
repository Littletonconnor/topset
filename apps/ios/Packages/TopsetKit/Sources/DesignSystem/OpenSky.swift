import SwiftUI

/// The sky behind the top of a page, from the very top of the screen: words over it, then mountains, the plate and the
/// ground round whatever the page stands there. The mountains stay under `clear`, so words of any height have sky
/// behind them. It fills its frame and says nothing to VoiceOver.
public struct OpenSky: View, Equatable {
    private let light: TrailLight
    private let clear: CGFloat
    private let floor: CGFloat
    private let plate: CGPoint
    private let radius: CGFloat
    private let isLow: Bool

    /// - Parameters:
    ///   - clear: how far down the words go.
    ///   - floor: how far down the ground starts.
    ///   - plate: the middle of the plate in the sky.
    ///   - radius: half the plate.
    ///   - isLow: the far mountains stay under the words too, behind a picture as busy as a row of pins.
    public init(
        light: TrailLight, clear: CGFloat, floor: CGFloat, plate: CGPoint, radius: CGFloat, isLow: Bool = false
    ) {
        self.light = light
        self.clear = clear
        self.floor = floor
        self.plate = plate
        self.radius = radius
        self.isLow = isLow
    }

    public var body: some View {
        Canvas { context, size in
            let sun = CGRect(center: plate, radius: radius)
            LandPainter(size: size, light: light, sun: sun).sky(depth: floor, in: context)
            // The land is drawn as a picture of its own height, moved down to stand on the floor.
            let land = Self.land(clear: clear, floor: floor)
            let painter = LandPainter(
                size: CGSize(width: size.width, height: land.height), light: light,
                sun: sun.offsetBy(dx: 0, dy: -land.top)
            )
            var lowered = context
            lowered.translateBy(x: 0, y: land.top)
            let foot = floor - land.top
            let far = isLow ? LandPainter.farUnderTitle : LandPainter.far
            painter.mountains(.init(peaks: far, inks: light.far, foot: foot + 4), in: lowered)
            painter.haze(foot: foot, height: land.height * 0.2, opacity: 0.45, in: lowered)
            painter.mountains(.init(peaks: LandPainter.near, inks: light.near, foot: foot + 6), in: lowered)
            let whole = LandPainter(size: size, light: light, sun: sun)
            whole.ground(under: { floor + 1.5 * sin($0 / max(size.width, 1) * 6) }, from: floor, in: context)
            whole.grain(in: context)
        }
        .background(alignment: .top) {
            light.sky[0].frame(height: LiftSky.above).offset(y: 1 - LiftSky.above)
        }
        .accessibilityHidden(true)
    }

    /// A picture whose near hills, at seven tenths of its height, start at `clear` and stand on `floor`.
    static func land(clear: CGFloat, floor: CGFloat) -> (top: CGFloat, height: CGFloat) {
        let height = min(max((floor - clear) / 0.2, 1), 560)
        return (floor - height * 0.9, height)
    }
}

#Preview {
    OpenSky(light: .day, clear: 220, floor: 380, plate: CGPoint(x: 300, y: 300), radius: 80)
        .frame(width: 402, height: 460)
}
