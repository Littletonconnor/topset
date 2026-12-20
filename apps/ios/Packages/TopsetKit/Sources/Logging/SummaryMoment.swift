import DesignSystem
import SwiftUI

/// The workout's one big moment, first on Workout complete: the gold star
/// for new bests, or a green arrow for the biggest gain on last time. The
/// medal grows in as the workout-done chime plays; with Reduce Motion it fades.
struct SummaryMoment: View {
    let moment: WorkoutSummaryText.Moment

    @State private var shown = false

    var body: some View {
        Card {
            VStack(spacing: Space.s2) {
                medal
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

    private var medal: some View {
        let best = moment.kind == .best
        let tint = best ? Palette.record : Palette.statusUp
        return Image(systemName: best ? "star.fill" : "arrow.up")
            .font(.topsetSymbolEmpty.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 76, height: 76)
            .background(tint.opacity(0.16), in: .circle)
            .accessibilityHidden(true)
    }
}
