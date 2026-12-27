import SwiftUI

/// Days trained as plates lying flat on a pin, one for each: a week of a month, or a month of a year. An
/// empty pin keeps a week off in its place. It says nothing to VoiceOver: the words beside it do.
public struct PlateStack: View {
    private let count: Int
    private let thickness: CGFloat

    /// The pin that shows over the top plate.
    private static let pin: CGFloat = 6
    private static let widest: CGFloat = 40

    /// - Parameter thickness: one plate's height with its gap, the same on every stack beside this one.
    public init(_ count: Int, thickness: CGFloat) {
        self.count = max(count, 0)
        self.thickness = thickness
    }

    public var body: some View {
        Canvas { context, size in
            let steel = CGRect(x: size.width / 2 - 2, y: 0, width: 4, height: size.height)
            context.fill(
                Path(roundedRect: steel, cornerRadius: 2),
                with: .linearGradient(
                    Gradient(colors: [0xD5D9DF, 0x8A909B].map(TrailLight.color)),
                    startPoint: CGPoint(x: steel.minX, y: 0), endPoint: CGPoint(x: steel.maxX, y: 0)))
            for plate in Self.plates(count, thickness: thickness, in: size) {
                StackPainter.fill(
                    Path(roundedRect: plate, cornerRadius: min(4.5, plate.height * 0.36)), in: plate, in: context)
            }
        }
        .frame(height: thickness * CGFloat(count) + Self.pin)
        .accessibilityHidden(true)
    }

    /// How thick a plate is where the tallest stack holds `most` of them.
    public nonisolated static func thickness(most: Int, in height: CGFloat) -> CGFloat {
        min(height / CGFloat(max(most, 1)), 14)
    }

    /// Each plate's place, from the foot up.
    static func plates(_ count: Int, thickness: CGFloat, in size: CGSize) -> [CGRect] {
        let gap = min(1.4, thickness * 0.25)
        let width = min(size.width, widest)
        return (0..<max(count, 0)).map { place in
            CGRect(
                x: (size.width - width) / 2, y: size.height - thickness * CGFloat(place + 1) + gap, width: width,
                height: thickness - gap)
        }
    }
}

#Preview {
    HStack(alignment: .bottom) {
        ForEach([3, 4, 0, 5, 2], id: \.self) { PlateStack($0, thickness: 14) }
    }
    .padding()
    .background(Palette.surface1)
}
