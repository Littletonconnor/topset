import DesignSystem
import Store
import SwiftUI

/// The workout's one big moment, first on Workout complete. A new best leads
/// with the gold star; then a lifetime milestone in ink; then the biggest gain
/// on last time with a green arrow. With none of them there is no card, and
/// the week leads the page on its own. The medal grows in as the
/// workout-done chime plays; with Reduce Motion it fades.
struct SummaryMoment: View {
    let moment: WorkoutSummaryText.Moment

    @State private var shown = false

    var body: some View {
        Card {
            VStack(spacing: Space.s2) {
                medal(moment.kind)
                    .scaleEffect(shown ? 1 : 0.6)
                    .opacity(shown ? 1 : 0)
                    .motion(.enter, value: shown)
                    .padding(.bottom, Space.s1)
                Text(verbatim: moment.title)
                    .font(.topsetTitle2)
                    .foregroundStyle(Palette.ink)
                ForEach(moment.lines, id: \.self) { line in
                    Text(verbatim: line)
                        .font(.topsetBody)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .onAppear { shown = true }
    }

    private func medal(_ kind: WorkoutSummaryText.Moment.Kind) -> some View {
        let symbol: String
        let tint: Color
        switch kind {
        case .best:
            symbol = "star.fill"
            tint = Palette.recordShape
        case .gain:
            symbol = "arrow.up"
            tint = Palette.statusUp
        case .milestone:
            symbol = "medal"
            tint = Palette.ink
        }
        return Image(systemName: symbol)
            .font(.topsetSymbolEmpty.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 76, height: 76).inFixedShape()
            .background(kind == .milestone ? Palette.track : tint.opacity(0.16), in: .circle)
            .accessibilityHidden(true)
    }
}
