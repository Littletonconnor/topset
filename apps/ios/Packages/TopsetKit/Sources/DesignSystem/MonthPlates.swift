import SwiftUI

/// A month as small plates, a row for each week and Monday first: a blue
/// plate for a day trained, a pale one for any other, and a ring round today.
/// It says nothing to VoiceOver: the words beside it do.
public struct MonthPlates: View {
    private let leading: Int
    private let trained: [Bool]
    private let today: Int?

    /// - Parameters:
    ///   - leading: the empty places before the 1st.
    ///   - trained: each day of the month, the 1st first.
    ///   - today: the day it is now, counting from 1.
    public init(leading: Int, trained: [Bool], today: Int?) {
        self.leading = max(leading, 0)
        self.trained = trained
        self.today = today
    }

    public var body: some View {
        Arriving { progress in
            Canvas { context, size in
                for (place, spot) in Self.spots(leading: leading, days: trained.count, in: size).enumerated() {
                    let day = place + 1
                    if trained[place], progress > 0 {
                        let share = Turns.share(place, of: trained.count, at: progress)
                        plate(
                            spot.insetBy(dx: spot.width / 2 * (1 - share), dy: spot.width / 2 * (1 - share)),
                            in: context)
                    } else {
                        context.fill(
                            Path(ellipseIn: spot), with: .color(Palette.surface3.opacity(day > today ?? .max ? 0.5 : 1))
                        )
                    }
                    if day == today {
                        context.stroke(
                            Path(ellipseIn: spot.insetBy(dx: -2, dy: -2)), with: .color(Palette.accentText),
                            lineWidth: 2)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// Where each day goes: seven to a row, against the trailing edge, with the same room over the first week as under the last.
    static func spots(leading: Int, days: Int, in size: CGSize) -> [CGRect] {
        let rows = max((leading + days + 6) / 7, 1)
        let step = min(size.width / 7, size.height / CGFloat(rows))
        let side = step * 0.8
        let edge = size.width - step * 7
        let top = (size.height - step * CGFloat(rows)) / 2
        return (0..<days).map { day in
            let place = leading + day
            return CGRect(
                x: edge + step * CGFloat(place % 7) + (step - side) / 2,
                y: top + step * CGFloat(place / 7) + (step - side) / 2, width: side, height: side)
        }
    }

    /// A plate face on: its rim, a lighter ring, and the hole.
    private func plate(_ spot: CGRect, in context: GraphicsContext) {
        context.fill(
            Path(ellipseIn: spot),
            with: LandPainter.down([0x2E8BFA, 0x0B50B4].map(TrailLight.color), from: spot.minY, to: spot.maxY))
        context.stroke(
            Path(ellipseIn: spot.insetBy(dx: spot.width * 0.24, dy: spot.width * 0.24)),
            with: .color(TrailLight.color(0x6DB5FF)), lineWidth: max(spot.width * 0.08, 0.5))
        context.fill(
            Path(ellipseIn: spot.insetBy(dx: spot.width * 0.38, dy: spot.width * 0.38)), with: .color(.white))
    }
}

#Preview {
    MonthPlates(leading: 1, trained: (1...31).map { [3, 7, 8, 10, 14, 15].contains($0) }, today: 17)
        .frame(width: 154, height: 128)
        .padding()
        .background(Palette.surface1)
}
