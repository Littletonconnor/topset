import DesignSystem
import SwiftUI
import Training

/// The time cell while the hold timer runs: 3, 2, 1, then the seconds held,
/// the cell filling in blue toward the planned time.
struct HoldCell: View {
    let timer: HoldTimer

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let date = context.date
            let count = timer.countdown(at: date)
            let text = count.map(String.init) ?? timeText(timer.held(at: date))
            Text(verbatim: text)
                .font(.system(.body, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .motion(.number, value: text)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(alignment: .leading) {
                    GeometryReader { proxy in
                        Palette.accentText.opacity(0.18)
                            .frame(width: proxy.size.width * timer.progress(at: date))
                    }
                }
                .background(Palette.fillControl)
                .clipShape(.rect(cornerRadius: Radius.xs))
                .frame(minHeight: HitTarget.min)
                .accessibilityLabel(Text(count == nil ? "Holding, \(text)" : "Starting in \(text)"))
        }
    }
}
