import SwiftUI

/// The land behind a loaded bar, its plate in the sky higher the more of the bar is full.
public struct BarSky: View, Animatable {
    private let light: TrailLight
    private var share: Double

    /// - Parameter share: how much of the bar is full, from 0 to 1.
    public init(light: TrailLight, share: Double) {
        self.light = light
        self.share = share
    }

    public var animatableData: Double {
        get { share }
        set { share = newValue }
    }

    private static let mountains = [
        Peak(0.16, 0.72, 0.4, 0.45), Peak(0.52, 0.62, 0.45, 0.5), Peak(1, 0.56, 0.45, 0.4),
    ]

    public var body: some View {
        Canvas { context, size in
            let ground = size.height * 0.88
            let radius = size.height * 0.44
            let sun = CGRect(
                center: CGPoint(x: size.width * 0.72, y: size.height * (0.78 - 0.3 * min(1, max(0, share)))),
                radius: radius)
            let painter = LandPainter(size: size, light: light, sun: sun, plate: light.wordPlate)
            painter.sky(bands: light.wordSky, in: context)
            painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: ground + 4), in: context)
            painter.haze(foot: ground, height: size.height * 0.3, opacity: 0.5, in: context)
            painter.ground(
                under: { ground + 1.5 * sin($0 / max(size.width, 1) * 6) }, from: ground, in: context)
            painter.grain(in: context)
        }
    }
}

#Preview { BarSky(light: .day, share: 0.6).frame(height: 160) }
