import DesignSystem
import SwiftUI

/// What a share card stands on: the landscape at sunset or at night, with the
/// lifter doing the lift when the card is about one, or a flat colour.
struct ShareBackdrop: View {
    let backdrop: ShareCard.Backdrop
    /// The lift to draw, on a card with room for it.
    let exerciseID: String?
    let size: ShareCard.Size

    var body: some View {
        switch backdrop {
        case .blue: Palette.accent
        case .black: Palette.bg
        case .sunset: land(.dusk)
        case .night: land(.night)
        }
    }

    /// Shaded at the top, where the words are.
    private func land(_ light: TrailLight) -> some View {
        Group {
            if let exerciseID {
                LiftScene(
                    exerciseID, light: light, across: size == .square ? 0.7 : 0.5, share: size == .square ? 0.54 : 0.44)
            } else {
                TrailStrip(walkers: [], light: light, faceSize: 0) { _ in EmptyView() }
            }
        }
        .overlay {
            LinearGradient(
                colors: [.black.opacity(0.4), .black.opacity(exerciseID == nil ? 0.5 : 0)], startPoint: .top,
                endPoint: exerciseID == nil ? .bottom : UnitPoint(x: 0.5, y: 0.65))
        }
    }
}
