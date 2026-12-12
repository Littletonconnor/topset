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
    let dayName: String
    let otherDays: [ProgramDay]
    let next: Prescription?
    let canShowHistory: Bool
    let fromWeek: Int
    let weeks: Int
    /// This week's number, when the exercise can also change for this week only.
    let week: Int?
    let onAction: (Action) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        NavigationStack {
            optionsList
                .navigationTitle(Text(verbatim: Catalog.name(prescription.exerciseID)))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.warning, trigger: confirming) { _, new in new }
    }

    private var changeSection: some View {
        Section {
            option(
                "Edit sets, reps and weight", detail: "Now \(PlanText.line(prescription))",
                "slider.horizontal.3", .edit)
            option(
                "Swap for another exercise", detail: "Keeps sets and reps", "arrow.left.arrow.right", .swap)
            if !otherDays.isEmpty {
                NavigationLink {
                    moveList
                } label: {
                    Label("Move to another day", systemImage: "calendar")
                }
            }
            option("Change order", detail: "Drag exercises in this day", "arrow.up.arrow.down", .reorder)
            if prescription.superset != nil {
                option("Split superset", detail: nil, "link", .superset)
            } else if let next {
                option("Superset with \(Catalog.name(next.exerciseID))", detail: nil, "link", .superset)
            }
            if canShowHistory {
                option("View history", detail: nil, "chart.xyaxis.line", .history)
            }
            if let week {
                option(
                    "Change this week only", detail: "Sets or weight, week \(week)", "calendar.badge.clock",
                    .adjustThisWeek)
                option(
                    "Swap this week only", detail: "Another exercise, week \(week)", "arrow.triangle.swap",
                    .swapThisWeek)
            }
        }
    }

    private var optionsList: some View {
        List {
            if confirming {
                confirmation
            } else {
                changeSection
                Section {
                    Button("Delete from program", systemImage: "trash", role: .destructive) {
                        withAnimation(.snappy) { confirming = true }
                    }
                }
            }
        }
    }

    private var confirmation: some View {
        Section {
            Button(role: .destructive) {
                run(.delete)
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "Delete from \(PlanText.weeks(from: fromWeek, to: weeks).lowercased())")
                        Text(verbatim: "Every remaining \(dayName)").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } icon: {
                    Image(systemName: "trash")
                }
            }
            if let week {
                option("Skip this week only", detail: "Week \(week); the plan stays as it is", "forward", .skipThisWeek)
            }
            Button("Cancel") { withAnimation(.snappy) { confirming = false } }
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

    private func option(_ title: String, detail: String?, _ systemImage: String, _ action: Action) -> some View {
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
