import DesignSystem
import Store
import SwiftUI

/// A lift on Workout complete: what it did today on the left, in orange when it fell short of the plan, and next
/// time's weight on the right with ↑, Same or ↓ under it. Opens the lift's sheet.
struct SummaryLiftRow: View {
    static let drawing: CGFloat = 44
    static let inset = Space.s4 + drawing + Space.s3

    private let lift: WorkoutResult.NextTime
    private let isBest: Bool
    private let sets: String?
    private let short: String?
    private let target: String?
    private let change: WorkoutSummaryText.Change?

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter short: how it fell short of the plan, "3 of 4 sets done."; nil when it didn't.
    init(_ lift: WorkoutResult.NextTime, isBest: Bool, short: String?) {
        self.lift = lift
        self.isBest = isBest
        self.short = short
        sets = WorkoutSummaryText.sets(lift)
        target = WorkoutSummaryText.target(lift).map { $0.unit.isEmpty ? $0.value : "\($0.value) \($0.unit)" }
        change = WorkoutSummaryText.change(lift)
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: Self.drawing)
            SideBySide {
                today
            } trailing: {
                next
            }
            Chevron()
        }
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
    }

    private var today: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Space.s1) {
                Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                if isBest { NewBestMark(.star) }
            }
            if let sets {
                Text(verbatim: sets).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            if let short {
                Text(verbatim: short).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.attention)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var next: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
            if let target {
                Text(verbatim: target).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                    .accessibilityLabel(Text("Next time \(target)"))
            }
            if let change { ChangeMark(change: change) }
        }
        .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
    }
}
