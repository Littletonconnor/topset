import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// What a long press on an exercise opens: a short list of changes, with
/// Delete last and confirmed in the same sheet, never by a button on the row.
struct SlotOptionsSheet: View {
    enum Action {
        case edit, swap, reorder, superset, history, delete
        case move(toDay: String)
        /// Sets or weight for this week's session only.
        case adjustThisWeek
        /// Another exercise in this week's session only.
        case swapThisWeek
        case skipThisWeek
    }

    let prescription: Prescription
    let otherDays: [ProgramDay]
    /// Another exercise on the day can join it in a superset.
    let canSuperset: Bool
    let canShowHistory: Bool
    let fromWeek: Int
    let weeks: Int
    /// This week's number, when the exercise can also change for this week only.
    let week: Int?
    /// Opens on Delete's question, from the row's ⋯.
    let deleting: Bool
    let onAction: (Action) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var asked = false

    /// Delete's question is showing.
    private var confirming: Bool { deleting || asked }

    var body: some View {
        NavigationStack {
            optionsList
                .navigationTitle(Text(verbatim: Catalog.name(prescription.exerciseID)))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .cue(trigger: confirming) { _, new in new ? .warning : nil }
    }

    /// Change, swap, move, superset, this week only, history: the same
    /// short list as the live workout's options, with Delete last.
    private var changeSection: some View {
        Section {
            option("Change sets and reps", "slider.horizontal.3", .edit)
            option("Swap exercise", "arrow.left.arrow.right", .swap)
            if !otherDays.isEmpty {
                NavigationLink {
                    moveList
                } label: {
                    Label("Move to another day", systemImage: "arrow.right")
                }
            }
            option("Change order", "arrow.up.arrow.down", .reorder)
            if prescription.superset != nil {
                option("Edit superset", "link", .superset)
            } else if canSuperset {
                option("Superset with…", "link", .superset)
            }
            if let week {
                NavigationLink {
                    thisWeekList(week)
                } label: {
                    Label("This week only", systemImage: "calendar")
                }
            }
            if canShowHistory {
                option("History", "chart.xyaxis.line", .history)
            }
        }
    }

    /// Changes to this week's session only; the plan stays as it is.
    private func thisWeekList(_ week: Int) -> some View {
        List {
            Section {
                option(
                    "Change sets or weight", detail: "Now \(PlanText.line(prescription))", "slider.horizontal.3",
                    .adjustThisWeek)
                option("Swap for another exercise", detail: "Keeps sets and reps", "arrow.triangle.swap", .swapThisWeek)
                option("Skip it", detail: "The rest of the day stays", "forward", .skipThisWeek)
            } footer: {
                Text(verbatim: "Week \(week) only. Next week goes back to the plan.")
            }
        }
        .navigationTitle("This week only")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var optionsList: some View {
        List {
            SceneSection(
                SceneCard(prescription.exerciseID, title: Text(verbatim: PlanText.line(prescription)), size: .strip))
            if confirming {
                confirmation
            } else {
                changeSection
                Section {
                    Button("Delete from program", systemImage: "trash", role: .destructive) {
                        Motion.animate(.layout) { asked = true }
                    }
                }
            }
        }
    }

    /// Delete asks which weeks, in the same sheet. Past sets always stay.
    private var confirmation: some View {
        Section {
            Button("Delete from \(PlanText.weeks(from: fromWeek, to: weeks).lowercased())", role: .destructive) {
                run(.delete)
            }
            if week != nil {
                Button("Delete from this week only", role: .destructive) { run(.skipThisWeek) }
            }
            Button("Cancel") { if deleting { dismiss() } else { Motion.animate(.layout) { asked = false } } }
                .foregroundStyle(Palette.ink)
        } header: {
            SectionLabel(verbatim: "Delete \(Catalog.name(prescription.exerciseID))?")
        } footer: {
            Text("Your past sets stay in your history and charts. Only the plan changes.")
        }
    }

    private var moveList: some View {
        List(otherDays) { day in
            Button {
                run(.move(toDay: day.dayKey))
            } label: {
                DayRow(day: day)
            }
        }
        .navigationTitle("Move to")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func option(_ title: String, detail: String? = nil, _ systemImage: String, _ action: Action) -> some View {
        Button {
            run(action)
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } icon: {
                Image(systemName: systemImage)
            }
        }
    }

    /// Hands the action over and closes. The caller runs it once the sheet
    /// is gone, so a sheet the action opens can appear.
    private func run(_ action: Action) {
        onAction(action)
        dismiss()
    }
}
