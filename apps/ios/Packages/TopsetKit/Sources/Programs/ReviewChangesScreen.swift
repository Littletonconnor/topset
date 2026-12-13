import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Every change before it is saved: who made it, the change as the title,
/// three figures, the changes by day, weekly sets against the range and
/// anything worth a look. Back keeps editing. For your own edit the dock
/// saves or discards; for an AI's draft you edited it accepts or rejects.
struct ReviewChangesScreen: View {
    enum Mode {
        /// Your edit to a program: it becomes this version number.
        case saveVersion(Int)
        /// An AI's draft you edited before accepting.
        case acceptEdited(drafter: String)
    }

    let review: PlanReview
    let mode: Mode
    let programName: String
    /// "from week 3, Monday Dec 14".
    let starts: String
    let startsShort: String
    let onSave: () -> Void
    let onDiscard: () -> Void

    @State private var confirming = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                ReviewSummary(summary)
                review.sections(drafter: drafter)
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Review changes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarTitleDisplayMode(.inline)
        .scrollEdgeEffectStyle(.hard, for: .all)
        .safeAreaBar(edge: .bottom) { dock }
    }

    private var title: String {
        switch mode {
        case .saveVersion: review.title(programName: programName)
        case .acceptEdited: "Accept with your edit?"
        }
    }

    private var drafter: String? {
        if case .acceptEdited(let name) = mode { return name }
        return nil
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            switch mode {
            case .saveVersion:
                ReviewAuthor(.you, name: String(localized: "Your edit"), meta: String(localized: "Not saved yet"))
            case .acceptEdited(let name):
                let yours = review.days.flatMap(\.changes).filter { $0.author == .you }.count
                ReviewAuthor(
                    .aiEditedByYou(name), name: String(localized: "\(name), edited by you"),
                    meta: yours == 1
                        ? String(localized: "You changed 1 thing") : String(localized: "You changed \(yours) things"))
            }
            Text(verbatim: title)
                .font(.topsetLargeTitle)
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
            return name + AttributedString(" becomes version \(number) \(starts).")
        case .acceptEdited:
            return AttributedString("Changes ") + name + AttributedString(" \(starts).")
        }
    }

    private var summary: [ReviewSummary.Cell] {
        let added = review.exercisesAfter - review.exercisesBefore
        let note = added == 0 ? nil : added > 0 ? "+\(added)" : "\(added)"
        let sets: ReviewSummary.Cell =
            review.setsBefore == review.setsAfter
            ? .init(String(localized: "Sets a week"), value: "\(review.setsAfter)")
            : .init(String(localized: "Sets a week"), value: "\(review.setsAfter)", before: "\(review.setsBefore)")
        return [
            .init(String(localized: "Exercises"), value: "\(review.exercisesAfter)", note: note), sets,
            .init(String(localized: "Starts"), value: startsShort),
        ]
    }

    private var dock: some View {
        VStack(spacing: Space.s2) {
            switch mode {
            case .saveVersion(let number):
                PrimaryButton("Save as version \(number)", action: onSave)
                Button("Discard changes", role: .destructive) { confirming = true }
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.alert)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .modifier(confirm)
                Text("Version \(number - 1) stays in the change log. Your AI sees version \(number) from now on.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink3).multilineTextAlignment(.center)
            case .acceptEdited(let name):
                PrimaryButton("Accept with your edit", systemImage: "checkmark", action: onSave)
                SecondaryButton("Reject draft") { confirming = true }
                    .modifier(confirm)
                Text("\(name) sees that you edited its draft.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink3).multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    /// Asks before discarding, on the button that asked, so iOS points the dialog at it.
    private var confirm: ConfirmDiscard {
        ConfirmDiscard(
            title: confirmTitle, action: confirmAction, message: confirmMessage, isPresented: $confirming,
            onDiscard: onDiscard)
    }

    private var confirmTitle: Text {
        switch mode {
        case .saveVersion: Text("Discard your changes?")
        case .acceptEdited(let name): Text("Reject \(name)'s draft?")
        }
    }

    private var confirmAction: LocalizedStringKey {
        switch mode {
        case .saveVersion: "Discard changes"
        case .acceptEdited: "Reject draft"
        }
    }

    private var confirmMessage: LocalizedStringKey {
        switch mode {
        case .saveVersion: "Your program stays as it is."
        case .acceptEdited: "Your program stays as it is, and your edits are dropped."
        }
    }
}

/// "Discard your changes?" with its one destructive choice.
private struct ConfirmDiscard: ViewModifier {
    let title: Text
    let action: LocalizedStringKey
    let message: LocalizedStringKey
    @Binding var isPresented: Bool
    let onDiscard: () -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(title, isPresented: $isPresented, titleVisibility: .visible) {
            Button(action, role: .destructive, action: onDiscard)
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text(message)
        }
    }
}
