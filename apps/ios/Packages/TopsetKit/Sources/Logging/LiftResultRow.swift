import DesignSystem
import Store
import SwiftUI
import Training

/// One lift of the finished workout: its name, today's sets, a new best in
/// words, then next time's weight with why it moved or held and what adds
/// weight after that. A lift still being learnt says what that means.
struct LiftResultRow: View {
    let next: WorkoutResult.NextTime
    let best: WorkoutResult.Best?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: next.name)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Spacer(minLength: Space.s2)
                    if best != nil { NewBestMark() }
                }
                if let sets = WorkoutSummaryText.sets(next) {
                    Text(verbatim: sets).font(.topsetBody).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                if let best {
                    Text(verbatim: WorkoutSummaryText.best(best))
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
            NextTimeLine(next: next)
            WhyLines(next: next)
            if let line = WorkoutSummaryText.calibrationLine(for: next) {
                Label {
                    Text(verbatim: line)
                } icon: {
                    Image(systemName: "gauge.with.dots.needle.33percent")
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Next 210 lb 4–6 reps" with Same, ↑ 10 lb or ↓ 15 lb on the right. The
/// words carry the meaning; only a rise is coloured, green as every gain is.
struct NextTimeLine: View {
    let next: WorkoutResult.NextTime

    var body: some View {
        if let target = WorkoutSummaryText.target(next) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text("Next").font(.topsetBody).foregroundStyle(Palette.ink2)
                Text(verbatim: target.unit.isEmpty ? target.value : "\(target.value) \(target.unit)")
                    .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                if let detail = target.detail {
                    Text(verbatim: detail).font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                if let change = WorkoutSummaryText.change(next) { ChangeMark(change: change) }
            }
        }
    }
}

/// Same, or the step up or down with its arrow.
struct ChangeMark: View {
    let change: WorkoutSummaryText.Change

    var body: some View {
        switch change {
        case .same:
            Label("Same", systemImage: "equal").modifier(ChangeStyle(color: Palette.ink2))
        case .up(let amount):
            Label {
                Text(verbatim: amount)
            } icon: {
                Image(systemName: "arrow.up")
            }
            .modifier(ChangeStyle(color: Palette.statusUp))
            .accessibilityLabel(Text("Up \(amount)"))
        case .down(let amount):
            Label {
                Text(verbatim: amount)
            } icon: {
                Image(systemName: "arrow.down")
            }
            .modifier(ChangeStyle(color: Palette.ink2))
            .accessibilityLabel(Text("Down \(amount)"))
        }
    }
}

struct ChangeStyle: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content.labelStyle(.titleAndIcon).font(.topsetFootnote.weight(.semibold)).foregroundStyle(color)
            .fixedSize()
    }
}

/// "Why" today's sets set next time's weight, and "To add weight": the sets
/// that earn the next jump ("Then" after a change).
struct WhyLines: View {
    let next: WorkoutResult.NextTime

    @Environment(\.effortScale) private var effort

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.s2, verticalSpacing: Space.s1) {
            GridRow {
                Text("Why").foregroundStyle(Palette.ink2)
                Text(verbatim: WorkoutSummaryText.why(next, effort: effort)).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let goal = WorkoutSummaryText.goal(next, effort: effort) {
                GridRow {
                    Text(verbatim: goal.label).foregroundStyle(Palette.ink2)
                    Text(verbatim: goal.text).foregroundStyle(Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .font(.topsetFootnote)
    }
}
