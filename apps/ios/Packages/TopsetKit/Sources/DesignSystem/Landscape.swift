import SwiftUI

/// The hills, the ground and the sky at one hour, with nobody in them: what
/// the bar stands in on a widget, and the back of a lifter's scene. It fills
/// its frame and says nothing to VoiceOver.
public struct Landscape: View {
    private let light: TrailLight
    private let layout: LiftSceneLayout?

    /// - Parameter light: the hour it is.
    public init(light: TrailLight) {
        self.init(light: light, layout: nil)
    }

    /// The land round a lifter who stands where `layout` says.
    init(light: TrailLight, layout: LiftSceneLayout?) {
        self.light = light
        self.layout = layout
    }

    public var body: some View {
        Canvas { context, size in
            // With nobody in it the sun is low, clear of the words over the sky.
            paint(layout ?? LiftSceneLayout(size: size, across: 0.6, share: 0), in: context)
        }
        .accessibilityHidden(true)
    }

    private func paint(_ layout: LiftSceneLayout, in context: GraphicsContext) {
        let size = layout.size
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: layout.ground)))
        if light == .night {
            for star in layout.stars { context.fill(Path(ellipseIn: star), with: .color(.white.opacity(0.75))) }
        }
        context.fill(Path(ellipseIn: layout.sun), with: .color(light.sun))
        for ridge in 0..<2 {
            context.fill(layout.below { layout.ridge(ridge, at: $0) }, with: .color(light.hills[ridge]))
        }
        context.fill(
            layout.below { layout.floor(at: $0) },
            with: .linearGradient(
                Gradient(colors: light.ground), startPoint: CGPoint(x: 0, y: layout.ground - 10),
                endPoint: CGPoint(x: 0, y: size.height + 10)))
        guard self.layout != nil else { return }
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 3))
            layer.fill(Path(ellipseIn: layout.shadow), with: .color(.black.opacity(0.22)))
        }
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
