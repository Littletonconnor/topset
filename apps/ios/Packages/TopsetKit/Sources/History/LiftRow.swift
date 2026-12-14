import DesignSystem
import SwiftUI

/// One exercise of the day: its art and name, the lifts it was supersetted
/// with, then a line of chips per workout.
struct LiftRow: View {
    let lift: DaySummary.Lift
    let isBest: Bool

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 44)
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if isBest { Badge(verbatim: "PR", prominent: true) }
                }
                if !lift.supersetWith.isEmpty {
                    Text(verbatim: "Superset with \(lift.supersetWith.formatted(.list(type: .and)))")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                ForEach(lift.lines) { line in
                    HStack(alignment: .top, spacing: Space.s2) {
                        if let start = line.startedAt {
                            Text(start, format: .dateTime.hour().minute())
                                .font(.topsetFootnote)
                                .monospacedDigit()
                                .foregroundStyle(Palette.ink2)
                                .frame(minHeight: 30)
                        }
                        SetChips(chips: line.chips)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron().frame(height: 44)
        }
        .padding(Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this exercise's history")
    }
}
