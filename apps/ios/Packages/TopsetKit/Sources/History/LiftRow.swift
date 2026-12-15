import DesignSystem
import SwiftUI

/// One lift of the day: its drawing and name (gold PR when it set its best
/// estimate that day), the lifts it was supersetted with, then its sets as one
/// line per weight with RPE under it, a line per workout led by its start
/// time. On the right, what moved since the lift last ran.
struct LiftRow: View {
    let lift: DaySummary.Lift
    let isBest: Bool
    /// Since the lift's session before this day; nil until it has loaded.
    let change: SessionChange?

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 44)
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if isBest { Badge(verbatim: "PR", tone: .record) }
                }
                if let supersetText = lift.supersetText {
                    Text(verbatim: supersetText)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                ForEach(lift.lines) { line in
                    VStack(alignment: .leading, spacing: 2) {
                        if let start = line.startedAt {
                            Text("Started \(start.formatted(date: .omitted, time: .shortened))")
                                .font(.topsetMicro).textCase(.uppercase).tracking(0.4)
                                .foregroundStyle(Palette.ink3)
                                .padding(.top, Space.s1)
                        }
                        SetLineView(line: line.line, style: .callout)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let change { ChangeLabel(change: change).padding(.top, 2) }
        }
        .padding(Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }
}
