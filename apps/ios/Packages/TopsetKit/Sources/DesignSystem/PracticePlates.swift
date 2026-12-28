import SwiftUI

/// How far through the practice the lifter is, as a sleeve on the guide's
/// card: a plate slides on for each page whose thing was done, the page they
/// are on is outlined, and the rest wait as faint plates.
struct PracticePlates: View {
    /// Whether each page's thing was done, in order.
    let done: [Bool]
    /// The page on screen.
    let current: Int

    private static let plate = CGSize(width: 11, height: 24)
    /// How far out a plate starts before it slides on.
    private static let slide: CGFloat = 14

    var body: some View {
        HStack(spacing: 5) {
            ForEach(done.indices, id: \.self) { page in plate(page) }
        }
        .padding(.horizontal, Space.s2)
        .background {
            Capsule()
                .fill(LinearGradient(colors: Self.steel, startPoint: .top, endPoint: .bottom))
                .frame(height: 5)
        }
        .motion(.weight, value: done)
        .motion(.tap, value: current)
        .inFixedShape()
        .accessibilityHidden(true)
    }

    private static let steel = [0xF2F4F7, 0x8A909B].map { TrailLight.color($0) }

    private func plate(_ page: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 3.5, style: .continuous)
        return ZStack {
            shape.fill(TrailLight.night.near.lit)
            shape
                .fill(LinearGradient(gradient: StackPainter.plate, startPoint: .leading, endPoint: .trailing))
                .opacity(done[page] ? 1 : 0)
                .offset(x: done[page] ? 0 : Self.slide)
        }
        .overlay {
            if page == current { shape.inset(by: -2.5).stroke(.white, lineWidth: 1.5) }
        }
        .frame(width: Self.plate.width, height: Self.plate.height)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s4) {
        PracticePlates(done: [false, false, false, false, false], current: 0)
        PracticePlates(done: [true, true, false, false, false], current: 2)
        PracticePlates(done: [true, true, true, true, true], current: 4)
    }
    .padding()
    .background(TrailLight.night.sky[1])
}
