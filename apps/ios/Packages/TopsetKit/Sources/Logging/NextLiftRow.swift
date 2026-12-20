import DesignSystem
import Store
import SwiftUI

/// A lift under Next time: its name, then next time's weight with ↑, Same
/// or ↓ under it. Opens the lift's sheet.
struct NextLiftRow: View {
    let next: WorkoutResult.NextTime

    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: next.name)
                .font(.topsetBody.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                if let target = WorkoutSummaryText.target(next) {
                    Text(verbatim: target.unit.isEmpty ? target.value : "\(target.value) \(target.unit)")
                        .font(.topsetHeadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink)
                }
                if let change = WorkoutSummaryText.change(next) { ChangeMark(change: change) }
            }
            Chevron()
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
    }
}
