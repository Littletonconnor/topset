import SwiftUI

/// A bar lying along the ground under a page's picture.
public struct GroundBar: View {
    private let light: TrailLight

    public init(light: TrailLight) {
        self.light = light
    }

    public var body: some View {
        Canvas { context, size in
            let steel = light.steel
            let shine = LandPainter.down([steel.bright, steel.face], from: 0, to: size.height)
            let middle = size.height / 2
            context.fill(
                Path(roundedRect: CGRect(x: 0, y: middle - 2.2, width: size.width, height: 4.4), cornerRadius: 2.2),
                with: shine)
            let sleeve = size.width * 0.2
            for left in [0, size.width - sleeve] {
                context.fill(
                    Path(roundedRect: CGRect(x: left, y: middle - 4.2, width: sleeve, height: 8.4), cornerRadius: 3),
                    with: shine)
            }
            for collar in [sleeve, size.width - sleeve - 4] {
                context.fill(
                    Path(roundedRect: CGRect(x: collar, y: 0, width: 4, height: size.height), cornerRadius: 1.5),
                    with: .color(steel.bright))
            }
        }
        .frame(height: 13)
        .accessibilityHidden(true)
    }
}

#Preview {
    GroundBar(light: .day).padding().background(TrailLight.day.ground)
}
