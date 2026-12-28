import Contracts
import DesignSystem
import Store
import SwiftUI

/// An exercise's ⋯ and long press while a day is edited. Everything here
/// changes the program; the day's own page changes one week.
struct SlotOptionsMenu: View {
    enum Action {
        case edit, swap, reorder, superset, history, delete
        case move(toDay: String)
    }

    let otherDays: [ProgramDay]
    /// "Edit superset" for one already paired, "Superset with…" when it can be; nil for neither.
    let superset: String?
    let canShowHistory: Bool
    let onAction: (Action) -> Void

    var body: some View {
        Button("Edit sets, reps and weight", systemImage: "slider.horizontal.3") { onAction(.edit) }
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
        if canShowHistory {
            Button("History", systemImage: "chart.xyaxis.line") { onAction(.history) }
        }
        Section {
            Button("Delete from program", systemImage: "trash", role: .destructive) { onAction(.delete) }
        }
    }
}
