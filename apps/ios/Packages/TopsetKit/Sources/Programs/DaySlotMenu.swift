import DesignSystem
import Store
import SwiftUI

/// An exercise's ⋯ and long press on a program day. Each change is here once:
/// how long it lasts is asked after it is made, when it can be either.
struct DaySlotMenu: View {
    enum Action {
        case edit, swap, skip, ask, history
    }

    let row: DayWeek.Row
    /// The day is this week's, so one workout can skip the exercise.
    let canSkip: Bool
    let canAsk: Bool
    let onAction: (Action) -> Void

    var body: some View {
        if !row.skipped {
            Section {
                Button("Edit sets, reps and weight", systemImage: "slider.horizontal.3") { onAction(.edit) }
                Button("Swap exercise", systemImage: "arrow.left.arrow.right") { onAction(.swap) }
                if canSkip { Button("Skip this week", systemImage: "forward") { onAction(.skip) } }
            }
        }
        Section {
            if canAsk { Button("Ask your AI", systemImage: "sparkles") { onAction(.ask) } }
            Button("History", systemImage: "chart.xyaxis.line") { onAction(.history) }
        }
    }
}
