import DesignSystem
import SwiftUI

/// The circle at the front of one of a few answers, filled on the one picked.
struct RadioMark: View {
    let isSelected: Bool

    var body: some View {
        Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
            .font(.title2)
            .inFixedShape()
            .foregroundStyle(isSelected ? Palette.accentText : Palette.ink3)
            .accessibilityHidden(true)
    }
}
