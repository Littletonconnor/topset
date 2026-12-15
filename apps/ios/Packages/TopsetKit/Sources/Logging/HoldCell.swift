import DesignSystem
import SwiftUI
import Training

/// The time cell while the hold timer runs: 3, 2, 1, then the seconds held,
/// the cell filling in blue toward the planned time.
struct HoldCell: View {
    let timer: HoldTimer
    /// The field's title, "Time".
    let title: String

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let date = context.date
            let count = timer.countdown(at: date)
            let text = count.map(String.init) ?? timeText(timer.held(at: date))
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title)
                    .font(.topsetMicro).textCase(.uppercase).tracking(0.6)
                    .foregroundStyle(Palette.ink2)
                Text(verbatim: text)
                    .numberStyle(.md)
                    .contentTransition(.numericText())
                    .motion(.number, value: text)
                    .foregroundStyle(Palette.ink)
            }
            .padding(.horizontal, Space.s3)
            .frame(maxWidth: .infinity, minHeight: SetCard.field, maxHeight: SetCard.field, alignment: .leading)
            .background(alignment: .leading) {
                GeometryReader { proxy in
                    Palette.accentText.opacity(0.18)
                        .frame(width: proxy.size.width * timer.progress(at: date))
                }
            }
            .background(Palette.fillControl)
            .clipShape(.rect(cornerRadius: Radius.md))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(count == nil ? "Holding, \(text)" : "Starting in \(text)"))
        }
    }
}
