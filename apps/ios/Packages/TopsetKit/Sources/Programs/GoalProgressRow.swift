import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One goal on the check-in: the lift and its status, the best set now against
/// the goal set, a bar from where the block started (empty) to the goal
/// (full), and what is left with next time's set.
struct GoalProgressRow: View {
    let line: WeeklyCheckIn.GoalLine
    let weeksLeft: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SideBySide(alignment: .firstTextBaseline) {
                Text(verbatim: line.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            } trailing: {
                if let status = line.progress?.status {
                    Text(verbatim: CheckInText.status(status)).font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Self.colour(status))
                }
            }
            Text(verbatim: CheckInText.goalLine(line)).font(.topsetBody).monospacedDigit()
                .foregroundStyle(Palette.ink2)
            if let progress = line.progress {
                GoalBar(share: progress.share, reached: progress.status == .reached)
                if let foot = CheckInText.goalFoot(line, weeksLeft: weeksLeft) {
                    Text(verbatim: foot).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    /// Green when reached or ahead, orange when behind or flat, ink otherwise.
    static func colour(_ status: GoalStatus) -> Color {
        switch status {
        case .reached, .ahead: Palette.statusUp
        case .behind, .flat: Palette.attention
        case .onPace: Palette.ink
        }
    }
}

/// From the block's start (empty) to the goal (full).
struct GoalBar: View {
    let share: Double
    let reached: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(reached ? Palette.statusUp : Palette.accent)
                    .frame(width: max(8, proxy.size.width * min(1, max(0, share))))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// One highlight: what happened, why it matters, and its next step as a pill, which reads Done once used.
struct HighlightRow: View {
    let item: CheckInHighlight
    /// Whether its button was used, so it can't change the program twice.
    var isDone = false
    let act: (CheckInHighlight) -> Void

    var body: some View {
        let text = CheckInText.highlight(item)
        HStack(alignment: .top, spacing: Space.s3) {
            mark.frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: text.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: text.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if isDone {
                    Label("Done", systemImage: "checkmark")
                        .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                        .padding(.top, Space.s1)
                } else if let button = text.button {
                    Button(button) { act(item) }
                        .buttonStyle(.pill)
                        .padding(.top, Space.s1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
    }

    /// A new best keeps its gold star; anything else is a quiet symbol, orange when it asks for a decision.
    @ViewBuilder private var mark: some View {
        if let symbol = Self.symbol(item.kind) {
            Image(systemName: symbol).font(.body.weight(.semibold))
                .inFixedShape()
                .foregroundStyle(item.asksForDecision ? Palette.attention : Palette.ink2)
        } else {
            NewBestMark(.star).padding(.top, Space.s1)
        }
    }

    /// Nil for a new best, which shows as `NewBestMark`.
    static func symbol(_ kind: CheckInHighlight.Kind) -> String? {
        switch kind {
        case .goalBehind: "arrow.down.right"
        case .muscleAdd: "plus.circle"
        case .ratingsHarder: "gauge.with.dots.needle.67percent"
        case .muscleRemove: "minus.circle"
        case .stalled: "pause.circle"
        case .shortWeek: "calendar"
        case .record: nil
        case .goalReachedEarly: "flag.checkered"
        }
    }
}
