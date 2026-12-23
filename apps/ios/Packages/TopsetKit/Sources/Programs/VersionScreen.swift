import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One version from the change log: who made it and when, what it changed
/// against the version before (the Review changes layout), and one grey
/// action named for what it does. Undo asks once, in a sheet.
struct VersionScreen: View {
    let program: Program
    let number: Int
    /// After an undo or a go-back: what to say, and how to redo it.
    let onChanged: (ToastMessage) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false
    /// Worked out once per version, not on every render (RFC 0008).
    @State private var review: PlanReview?

    var body: some View {
        // A ZStack, not a Group: with no review yet a Group holds no view, so
        // its onChange never runs and the screen stays blank.
        ZStack {
            Palette.bg.ignoresSafeArea()
            if let version {
                if let review { content(version, review: review) }
            } else {
                EmptyPage(
                    "front-rack-carry", title: Text("This version was removed"),
                    detail: Text("Go back for the versions you have."))
            }
        }
        .navigationTitle(Text(verbatim: "Version \(number)"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: number, initial: true) {
            guard let version else { return }
            review = PlanReview(from: previous?.plan, to: version.plan) { Catalog.exercise($0)?.input }
        }
    }

    private var version: ProgramVersion? { program.versions.first { $0.number == number } }
    private var previous: ProgramVersion? { program.versions.first { $0.number == number - 1 } }
    private var isCurrent: Bool { program.current?.number == number && program.status == .active }

    private func content(_ version: ProgramVersion, review: PlanReview) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ReviewAuthor(
                        ProgramTimeline.who(version.authorName), name: version.authorName,
                        meta:
                            "\(ProgramTimeline.when(version.createdAt, now: .now, calendar: .current)) · version \(number)\(isCurrent ? " · current" : "")"
                    )
                    SceneCard(
                        version.plan.leadLift ?? "back-squat",
                        title: Text(verbatim: number == 1 ? "Built \(version.plan.name)" : version.summary),
                        detail: Text(verbatim: "\(program.name), from week \(version.effectiveFromWeek)."))
                    if let reason = version.reason, !reason.isEmpty {
                        ReviewQuote(reason).padding(.top, Space.s2)
                    }
                }
                ReviewSummary([
                    .init(
                        "Exercises", value: "\(review.exercisesAfter)",
                        note: previous == nil || review.exercisesAfter == review.exercisesBefore
                            ? nil : String(format: "%+d", review.exercisesAfter - review.exercisesBefore)),
                    previous == nil || review.setsBefore == review.setsAfter
                        ? .init("Sets a week", value: "\(review.setsAfter)")
                        : .init("Sets a week", value: "\(review.setsAfter)", before: "\(review.setsBefore)"),
                    .init("From", value: "Wk \(version.effectiveFromWeek)"),
                ])
                review.sections()
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s6)
        }
        .scrollEdgeEffectStyle(.hard, for: .all)
        .safeAreaBar(edge: .bottom) {
            if let action = action(version) {
                VStack(spacing: Space.s2) {
                    CardButton(action.title, .gray, systemImage: "arrow.uturn.backward") { confirming = true }
                    Text(verbatim: action.footer)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2).multilineTextAlignment(.center)
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .sheet(isPresented: $confirming) {
            if let action = action(version) {
                UndoSheet(
                    lift: version.plan.leadLift ?? "back-squat", title: action.sheetTitle, steps: action.steps,
                    confirm: action.confirm
                ) {
                    confirming = false
                    perform(version)
                }
            }
        }
    }

    private struct Action {
        let title: LocalizedStringKey
        let footer: String
        let sheetTitle: String
        let steps: [(String, String)]
        let confirm: LocalizedStringKey
    }

    /// Undo for the current version, go back for an older one, nothing for
    /// version 1 of the running program or any version of an ended one.
    private func action(_ version: ProgramVersion) -> Action? {
        guard program.status == .active, let current = program.current else { return nil }
        let next = current.number + 1
        if isCurrent {
            guard let previous else { return nil }
            return Action(
                title: "Undo this change",
                footer:
                    "Your program goes back to version \(previous.number)’s plan, saved as version \(next). Nothing is deleted.",
                sheetTitle: "Undo “\(version.summary)”?",
                steps: [
                    (
                        "Back to version \(previous.number)’s plan",
                        "From this week on. Your logged workouts don’t change."
                    ),
                    ("Saved as version \(next)", "Version \(number) stays in the log, so you can redo it."),
                ],
                confirm: "Undo change")
        }
        return Action(
            title: "Go back to this version",
            footer: "Saved as version \(next), from this week on. Nothing is deleted.",
            sheetTitle: "Go back to version \(number)?",
            steps: [
                (
                    "Your program becomes version \(number)’s plan",
                    "From this week on. Your logged workouts don’t change."
                ),
                ("Saved as version \(next)", "Version \(current.number) stays in the log, so you can come back to it."),
            ],
            confirm: "Go back")
    }

    private func perform(_ version: ProgramVersion) {
        let book = ProgramBook(context: context)
        let undone = isCurrent ? version : program.current
        if isCurrent, let entry = book.entry(creating: version, of: program), entry.isUndoable {
            book.undo(entry)
        } else if isCurrent, let previous {
            book.restore(previous, of: program)
        } else {
            book.restore(version, of: program)
        }
        let saved = program.current?.number ?? number
        if let undone {
            onChanged(
                .redo(String(localized: "Undone. Saved as version \(saved).")) { [context] in
                    ProgramBook(context: context).restore(undone, of: program)
                })
        }
        dismiss()
    }
}
