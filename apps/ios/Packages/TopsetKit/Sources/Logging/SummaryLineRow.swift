import DesignSystem
import SwiftUI

/// One line of Went well or Work on: a tinted symbol, what happened, and
/// the detail under it. Green is a gain, orange a lift short of its plan,
/// grey a lift coming down. A line about one lift opens its sheet.
struct SummaryLineRow: View {
    let line: WorkoutSummaryText.Line

    var body: some View {
        HStack(spacing: Space.s3) {
            SummarySymbol(kind: line.kind)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: line.title)
                    .font(.topsetBody.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                if let detail = line.detail {
                    Text(verbatim: detail)
                        .font(.topsetFootnote)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if line.exerciseID != nil { Chevron() }
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
    }
}

/// The symbol at the start of a summary line, in a tinted circle.
struct SummarySymbol: View {
    let kind: WorkoutSummaryText.Line.Kind

    var body: some View {
        Image(systemName: name)
            .font(.topsetFootnote.weight(.bold))
            .foregroundStyle(tint)
            .frame(width: 30, height: 30).inFixedShape()
            .background(tint.opacity(0.16), in: .circle)
            .accessibilityHidden(true)
    }

    private var name: String {
        switch kind {
        case .gain: "arrow.up"
        case .done: "checkmark"
        case .work: "scope"
        case .down: "arrow.down"
        }
    }

    private var tint: Color {
        switch kind {
        case .gain, .done: Palette.statusUp
        case .work: Palette.attention
        case .down: Palette.ink2
        }
    }
}
