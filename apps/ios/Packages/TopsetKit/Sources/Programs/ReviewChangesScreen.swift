import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Every change before it is saved: the change as the title, the figures
/// that move, the changes by day, weekly sets against the range and anything
/// worth a look. Back keeps editing and ✓ saves; the edit sheet's ✕ already
/// asks before dropping changes, so your own edit has no Discard here. For
/// an AI's draft you edited, ✓ accepts and Reject sits at the end.
struct ReviewChangesScreen: View {
    enum Mode {
        /// Your edit to a program: it becomes this version number.
        case saveVersion(Int)
        /// An AI's draft you edited before accepting.
        case acceptEdited(drafter: String)
    }

    let review: PlanReview
    /// The plan as it will be saved, for the fit check.
    let plan: ProgramSpec
    let mode: Mode
    let programName: String
    /// "from this week", or "from week 3, Monday, Dec 14".
    let starts: String
    let onSave: () -> Void
    let onDiscard: () -> Void

    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @Environment(\.modelContext) private var context
    @State private var confirming = false
    /// The plan's fit check, worked out when the plan changes.
    @State private var fit: ProgramFit?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if let fit { FitCheckCard(rows: fit.cardRows, asIs: asIs) }
                if let summary {
                    ReviewSummary(summary)
                } else {
                    ReviewNotice(.clear, title: same)
                }
                review.sections(drafter: drafter)
                if case .acceptEdited = mode { reject }
                Text(footer)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .onChange(of: plan, initial: true) { fit = ProgramFit.check(plan, in: context) }
        .navigationTitle("Review changes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarTitleDisplayMode(.inline)
        .scrollEdgeEffectStyle(.hard, for: .all)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm, action: onSave) {
                    Image(systemName: "checkmark")
                }
                .accessibilityLabel(Text(saveTitle))
            }
        }
    }

    private var asIs: LocalizedStringKey {
        switch mode {
        case .saveVersion: "You can still save it as is."
        case .acceptEdited: "You can still accept it as is."
        }
    }

    private var title: String {
        switch mode {
        case .saveVersion: review.title
        case .acceptEdited: "Accept with your edit?"
        }
    }

    private var saveTitle: String {
        switch mode {
        case .saveVersion(let number): String(localized: "Save as version \(number)")
        case .acceptEdited: String(localized: "Accept with your edit")
        }
    }

    private var drafter: String? {
        if case .acceptEdited(let name) = mode { return name }
        return nil
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if case .acceptEdited(let name) = mode {
                let yours = review.days.flatMap(\.changes).filter { $0.author == .you }.count
                ReviewAuthor(
                    .aiEditedByYou(name), name: String(localized: "\(name), edited by you"),
                    meta: yours == 1
                        ? String(localized: "You changed 1 thing") : String(localized: "You changed \(yours) things"))
            }
            Text(verbatim: title)
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var subtitle: AttributedString {
        var name = AttributedString(programName)
        name.foregroundColor = Palette.ink
        name.font = .topsetFootnote.weight(.semibold)
        switch mode {
        case .saveVersion(let number):
            return name + AttributedString(" saves as version \(number), \(starts).")
        case .acceptEdited:
            return AttributedString("Changes ") + name + AttributedString(" \(starts).")
        }
    }

    /// Only the figures that move; nil when none do.
    private var summary: [ReviewSummary.Cell]? {
        var cells: [ReviewSummary.Cell] = []
        let added = review.exercisesAfter - review.exercisesBefore
        if added != 0 {
            cells.append(
                .init(
                    String(localized: "Exercises"), value: "\(review.exercisesAfter)",
                    note: added > 0 ? "+\(added)" : "\(added)"))
        }
        if review.setsBefore != review.setsAfter {
            cells.append(
                .init(String(localized: "Sets a week"), value: "\(review.setsAfter)", before: "\(review.setsBefore)"))
        }
        return cells.isEmpty ? nil : cells
    }

    /// "Same 18 exercises and 60 sets a week."
    private var same: String {
        String(localized: "Same \(review.exercisesAfter) exercises and \(review.setsAfter) sets a week.")
    }

    private var footer: String {
        switch mode {
        case .saveVersion(let number):
            let kept = String(localized: "Version \(number - 1) stays in the change log.")
            return connections.isEmpty
                ? kept : kept + " " + String(localized: "Your AI sees version \(number) from now on.")
        case .acceptEdited(let name):
            return String(localized: "\(name) sees that you edited its draft.")
        }
    }

    /// Asks first, on the button that asked, so iOS points the dialog at it.
    private var reject: some View {
        Button("Reject draft", role: .destructive) { confirming = true }
            .font(.topsetHeadline)
            .foregroundStyle(Palette.alert)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .confirmationDialog(
                Text("Reject \(drafter ?? "")'s draft?"), isPresented: $confirming, titleVisibility: .visible
            ) {
                Button("Reject draft", role: .destructive, action: onDiscard)
                Button("Keep editing", role: .cancel) {}
            } message: {
                Text("Your program stays as it is, and your edits are dropped.")
            }
    }
}
