import Contracts
import DesignSystem
import Store
import SwiftUI

/// An exercise's ⋯ while a day is edited: the choices of `SlotOptionsSheet`
/// as a menu. Delete opens the sheet on its question.
struct SlotOptionsMenu: View {
    let otherDays: [ProgramDay]
    /// "Edit superset" for one already paired, "Superset with…" when it can be; nil for neither.
    let superset: String?
    let canShowHistory: Bool
    /// The exercise can also change for this week only.
    let changesThisWeek: Bool
    let onAction: (SlotOptionsSheet.Action) -> Void
    let onDelete: () -> Void

    var body: some View {
        Button("Change sets and reps", systemImage: "slider.horizontal.3") { onAction(.edit) }
        Button("Swap exercise", systemImage: "arrow.left.arrow.right") { onAction(.swap) }
        if !otherDays.isEmpty {
            Menu("Move to another day", systemImage: "arrow.right") {
                ForEach(otherDays) { day in
                    Button {
                        onAction(.move(toDay: day.dayKey))
                    } label: {
                        Text(verbatim: day.name)
                    }
                }
            }
        }
        Button("Change order", systemImage: "arrow.up.arrow.down") { onAction(.reorder) }
        if let superset {
            Button {
                onAction(.superset)
            } label: {
                Label(superset, systemImage: "link")
            }
        }
        if changesThisWeek {
            Menu("This week only", systemImage: "calendar") {
                Button("Change sets or weight", systemImage: "slider.horizontal.3") { onAction(.adjustThisWeek) }
                Button("Swap for another exercise", systemImage: "arrow.triangle.swap") { onAction(.swapThisWeek) }
                Button("Skip it", systemImage: "forward") { onAction(.skipThisWeek) }
            }
        }
        if canShowHistory {
            Button("History", systemImage: "chart.xyaxis.line") { onAction(.history) }
        }
        Section {
            Button("Delete from program", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }
}
