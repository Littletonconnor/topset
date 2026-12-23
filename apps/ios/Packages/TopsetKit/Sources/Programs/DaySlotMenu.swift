import DesignSystem
import Store
import SwiftUI

/// An exercise's ⋯ on a program day: the choices of `DaySlotSheet` as a menu,
/// each group named by what it touches.
struct DaySlotMenu: View {
    let row: DayWeek.Row
    /// This week's number, when the exercise can change for this week only.
    let thisWeek: Int?
    /// Whether the program can change from here on.
    let changesProgram: Bool
    let canAsk: Bool
    let onAction: (DaySlotSheet.Action) -> Void

    var body: some View {
        if let thisWeek, !row.skipped {
            Section("Week \(thisWeek) only") {
                Button("Change sets or weight", systemImage: "slider.horizontal.3") { onAction(.adjustThisWeek) }
                Button("Swap for another exercise", systemImage: "arrow.triangle.swap") { onAction(.swapThisWeek) }
                Button("Skip it", systemImage: "forward") { onAction(.skipThisWeek) }
            }
        }
        if changesProgram {
            Section("From now on") {
                Button("Swap for the rest of the program", systemImage: "arrow.left.arrow.right") {
                    onAction(.swapForProgram)
                }
                Button("Edit sets, reps and weight", systemImage: "square.and.pencil") { onAction(.editForProgram) }
            }
        }
        Section {
            if canAsk { Button("Ask your AI", systemImage: "sparkles") { onAction(.ask) } }
            Button("View history", systemImage: "chart.xyaxis.line") { onAction(.history) }
        }
    }
}
