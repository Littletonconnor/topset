import DesignSystem
import SwiftUI

/// A muscle's weekly sets as a loaded bar: a blue plate for each set the week
/// has, a dashed outline for each one to add. Half a set is half a plate.
struct SetsBar: View {
    let now: Double
    let aim: Double

    private static let height: CGFloat = 84
    private static let corner: CGFloat = 6

    var body: some View {
        HStack(spacing: Space.s1) {
            Capsule().fill(Palette.ink3).frame(width: 10, height: Self.height * 0.4)
            ForEach(0..<Self.plates(now: now, aim: aim), id: \.self) { place in
                plate(filled: Self.filled(place, now: now))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.height)
        .background(alignment: .leading) {
            Capsule().fill(Palette.track).frame(height: 8)
        }
        .accessibilityHidden(true)
    }

    private func plate(filled: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.corner)
        return ZStack(alignment: .bottom) {
            shape.fill(Palette.surface1)
            shape.fill(Palette.accentTint)
            Rectangle().fill(PlateColor.blue.fill).frame(height: Self.height * filled)
        }
        .clipShape(shape)
        .overlay {
            if filled < 1 {
                shape.strokeBorder(PlateColor.blue.fill, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }
        }
        .frame(maxWidth: 26)
    }

    /// One place for each set the week will have.
    static func plates(now: Double, aim: Double) -> Int {
        max(1, Int(max(now, aim).rounded(.up)))
    }

    /// How much of a place is filled: 1 for a set done, a half for half a set, 0 for one to add.
    static func filled(_ place: Int, now: Double) -> Double {
        min(1, max(0, now - Double(place)))
    }
}

#Preview {
    Card {
        VStack(spacing: Space.s4) {
            SetsBar(now: 6, aim: 10)
            SetsBar(now: 12.5, aim: 16)
        }
    }
    .padding()
    .background(Palette.bg)
}
