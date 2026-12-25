import DesignSystem
import Store
import SwiftUI

/// A lift under Next time: its name, then next time's weight with ↑, Same
/// or ↓ under it. Opens the lift's sheet.
struct NextLiftRow: View {
    let next: WorkoutResult.NextTime
    private let target: String?
    private let change: WorkoutSummaryText.Change?

    init(next: WorkoutResult.NextTime) {
        self.next = next
        target = WorkoutSummaryText.target(next).map { $0.unit.isEmpty ? $0.value : "\($0.value) \($0.unit)" }
        change = WorkoutSummaryText.change(next)
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            SideBySide {
                Text(verbatim: next.name)
                    .font(.topsetBody.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
            } trailing: {
                VStack(alignment: .trailing, spacing: 0) {
                    if let target {
                        Text(verbatim: target)
                            .font(.topsetHeadline)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                    if let change { ChangeMark(change: change) }
                }
            }
            Chevron()
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
    }
}
