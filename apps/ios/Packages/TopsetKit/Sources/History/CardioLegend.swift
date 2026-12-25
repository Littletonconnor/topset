import DesignSystem
import SwiftUI
import Training

/// Whose colour is whose under a cardio chart.
struct CardioLegend: View {
    let families: [CardioFamily]
    let words: RunningWords

    var body: some View {
        HStack(spacing: Space.s4) {
            ForEach(families, id: \.self) { family in
                HStack(spacing: Space.s1) {
                    Circle().fill(family.color).frame(width: 8, height: 8)
                    Text(verbatim: words.family(family)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
