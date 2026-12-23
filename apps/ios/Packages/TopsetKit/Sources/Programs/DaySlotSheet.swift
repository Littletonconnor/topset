import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// What a long press on an exercise of a program day opens: change it for
/// this week's session only, change it from now on as a new version, ask your
/// AI, or see its history. Each scope says what it touches, so the choice is
/// never a guess.
struct DaySlotSheet: View {
    enum Action {
        /// Sets or weight, this week's session only.
        case adjustThisWeek
        case swapThisWeek
        case skipThisWeek
        /// Another exercise from this week to the end of the program.
        case swapForProgram
        /// Sets, reps, weight and rest from this week on.
        case editForProgram
        case ask
        case history
    }

    let row: DayWeek.Row
    /// This week's number, when the exercise can change for this week only.
    let thisWeek: Int?
    /// "Weeks 4–8 · every Wednesday", when the program can change from here.
    let fromNowOn: String?
    let canAsk: Bool
    let onAction: (Action) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                SceneSection(
                    SceneCard(row.shown.exerciseID, title: Text(verbatim: PlanText.line(row.shown)), size: .strip))
                thisWeekSection
                fromNowOnSection
                Section {
                    if canAsk {
                        option("Ask your AI", detail: "Your words, that day only", "sparkles", .ask)
                    }
                    option("View history", detail: nil, "chart.xyaxis.line", .history)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Text(verbatim: Catalog.name(row.shown.exerciseID)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var thisWeekSection: some View {
        if let thisWeek, !row.skipped {
            Section {
                option(
                    "Change sets or weight", detail: "Now \(PlanText.line(row.shown))", "slider.horizontal.3",
                    .adjustThisWeek)
                option(
                    "Swap for another exercise", detail: "Keeps sets and reps", "arrow.triangle.swap",
                    .swapThisWeek)
                option("Skip it", detail: "The rest of the day stays", "forward", .skipThisWeek)
            } header: {
                SectionLabel(verbatim: "Week \(thisWeek) only")
            } footer: {
                Text("The plan stays as it is. Undo from this day or the change log.")
            }
        }
    }

    @ViewBuilder
    private var fromNowOnSection: some View {
        if let fromNowOn {
            Section {
                option(
                    "Swap for the rest of the program", detail: fromNowOn, "arrow.left.arrow.right",
                    .swapForProgram)
                option(
                    "Edit sets, reps and weight", detail: "Now \(PlanText.line(row.planned))",
                    "square.and.pencil", .editForProgram)
            } header: {
                SectionLabel("From now on")
            } footer: {
                Text("Saved as a new version of the program, so you can undo it.")
            }
        }
    }

    private func option(_ title: LocalizedStringKey, detail: String?, _ systemImage: String, _ action: Action)
        -> some View
    {
        Button {
            onAction(action)
            dismiss()
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } icon: {
                Image(systemName: systemImage)
            }
        }
    }
}
